import base64
import json
import logging
import os
from datetime import datetime
import pymysql
from pymysql.cursors import DictCursor
from requests_toolbelt.multipart import decoder

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# --- Database Configuration ---
DB_HOST = os.environ.get('DB_HOST')
DB_USER = os.environ.get('DB_USER')
DB_PASSWORD = os.environ.get('DB_PASSWORD')
# DB_NAME is now passed dynamically in the request

def get_db_connection(db_name):
    try:
        logger.info(f"Connecting to database '{db_name}' on host '{DB_HOST}'...")
        connection = pymysql.connect(
            host=DB_HOST,
            user=DB_USER,
            password=DB_PASSWORD,
            database=db_name,
            cursorclass=DictCursor,
            connect_timeout=10
        )
        logger.info("Database connection successful.")
        return connection
    except pymysql.MySQLError as e:
        logger.error("ERROR: Unexpected error: Could not connect to MySQL instance.")
        logger.error(e)
        raise e

def json_response(data, status=200):
    return {
        'statusCode': status,
        'body': json.dumps(data),
        'headers': {
            'Content-Type': 'application/json'
        }
    }

def _to_bool(value):
    if value is None:
        return None
    val_str = str(value).strip().lower()
    return val_str in ['true', '1', 't', 'y', 'yes', 'oo']

def _parse_date(date_str):
    if not date_str or not isinstance(date_str, str):
        return None
    try:
        # Assuming MM/DD/YYYY format from the form
        return datetime.strptime(date_str, '%m/%d/%Y').strftime('%Y-%m-%d')
    except ValueError:
        try:
            # Fallback for ISO format
            return datetime.fromisoformat(date_str).strftime('%Y-%m-%d')
        except ValueError:
            logger.warning(f"Could not parse date: {date_str}")
            return None

def _household_code_exists(cursor, code):
    if not code:
        return False
    cursor.execute("SELECT 1 FROM survey_household WHERE household_code=%s LIMIT 1", (code,))
    return cursor.fetchone() is not None

def _generate_household_code(cursor, form_data):
    date_part = datetime.now().strftime("%Y%m%d")
    barangay_part = str(form_data.get('barangay', 'XXXX'))[:4].upper()

    for _ in range(20):
        random_part = os.urandom(3).hex().upper()
        code = f"HH-{date_part}-{barangay_part}-{random_part}"
        if not _household_code_exists(cursor, code):
            return code
    # Fallback in case of collision
    return f"HH-{date_part}-{os.urandom(4).hex().upper()}"

def handle_refuse_survey_submit(db_conn, form_data):
    logger.info("Starting handle_refuse_survey_submit function.")
    cursor = db_conn.cursor()
    try:
        survey_status_map = {
            'Refuse': 'REFUSE',
            'Vacant house': 'VACANT HOUSE',
            'Non-usual of residence': 'NON-USUAL OF RESIDENCE',
            'Others': 'OTHERS',
        }

        # Insert into refuse_survey table
        refuse_sql = """
            INSERT INTO refuse_survey (
                survey_status, survey_status_others, latitude, longitude, capture_house, remarks,
                region, province, municipality, barangay,
                house_unit_block_lot_no, street_name, subdivision_village, purok_sitio,
                date_created
            ) VALUES (
                %(survey_status)s, %(survey_status_others)s, %(latitude)s, %(longitude)s,
                %(capture_house)s, %(remarks)s,
                %(region)s, %(province)s, %(municipality)s, %(barangay)s,
                %(house_unit_block_lot_no)s, %(street_name)s,
                %(subdivision_village)s, %(purok_sitio)s,
                %(date_created)s
            )
        """

        refuse_data = {
            'survey_status': survey_status_map.get(form_data.get('survey_status')),
            'survey_status_others': form_data.get('survey_status_others'),
            'latitude': form_data.get('latitude'),
            'longitude': form_data.get('longitude'),
            'capture_house': form_data.get('capture_house'),
            'remarks': form_data.get('remarks'),
            'region': form_data.get('region'),
            'province': form_data.get('province'),
            'municipality': form_data.get('municipality'),
            'barangay': form_data.get('barangay'),
            'house_unit_block_lot_no': form_data.get('house_unit_block_lot_no'),
            'street_name': form_data.get('street_name'),
            'subdivision_village': form_data.get('subdivision_village'),
            'purok_sitio': form_data.get('purok_sitio'),
            'date_created': form_data.get('created_at'),
        }

        cursor.execute(refuse_sql, refuse_data)
        refuse_id = cursor.lastrowid
        logger.info(f"Inserted into refuse_survey with id: {refuse_id}")

        # Insert into app_refuse_device_user table
        device_user_sql = """
            INSERT INTO app_refuse_device_user (
                refuse_id, credential_id, user_name, device_id, device_name, date_created
            ) VALUES (%s, %s, %s, %s, %s, %s)
        """
        cursor.execute(device_user_sql, (
            refuse_id, form_data.get('credential_id'), form_data.get('user_name'),
            form_data.get('device_id'), form_data.get('device_name'), form_data.get('created_at')
        ))
        logger.info(f"Inserted into app_refuse_device_user for refuse_id: {refuse_id}")

        db_conn.commit()
        logger.info("Refuse survey transaction committed successfully.")
        return {'status': 'success', 'message': 'Refuse survey data inserted successfully.', 'refuse_id': refuse_id}

    except Exception as e:
        db_conn.rollback()
        logger.error(f"Refuse survey transaction rolled back due to an error: {e}")
        return {'status': 'error', 'message': str(e)}
    finally:
        logger.info("Closing database cursor for refuse survey.")
        cursor.close()

def insert_survey_profiling(db_conn, form_data):
    logger.info("Starting insert_survey_profiling function.")
    cursor = db_conn.cursor()
    try:
        logger.info("Generating household code and respondent name...")
        household_code = _generate_household_code(cursor, form_data)
        respondent_name = ' '.join(filter(None, [
            form_data.get('first_name'),
            form_data.get('middle_name'),
            form_data.get('last_name')
        ])).strip()
        schooling_status_map = {
            'In School': 'IN_SCHOOL',
            'Out of School': 'OUT_OF_SCHOOL',
        }

        logger.info("Inserting into survey_household (main table)...")
        # == 1. Insert into survey_household (main table) ==
        household_sql = """
            INSERT INTO survey_household (
                household_code, respondent_name, first_name, middle_name, last_name,
                household_head_name, gender, is_lgbtqia,
                birthdate, age, email_address, mobile_number,
                barangay, purok_sitio, address, latitude, longitude,
                ethnicity, civil_status, religion, religion_other,
                valid_gov_id, valid_gov_id_other, valid_gov_id_number,
                highest_educ_attain, schooling_status, elementary_school_name,
                als_elementary_school_name, highschool_school_name,
                als_secondary_school_name, college_course, college_school_name,
                is_registered_voter, where_registered_voter, where_outside_marilao_voter, remarks,
                date_created, date_modified
            ) VALUES (
                %(household_code)s, %(respondent_name)s, %(first_name)s, %(middle_name)s,
                %(last_name)s, %(household_head_name)s, %(gender)s, %(is_lgbtqia)s,
                %(birthdate)s, %(age)s,
                %(email_address)s, %(mobile_number)s, %(barangay)s, %(purok_sitio)s,
                %(address)s, %(latitude)s, %(longitude)s,
                %(ethnicity)s, %(civil_status)s, %(religion)s, %(religion_other)s,
                %(valid_gov_id)s, %(valid_gov_id_other)s, %(valid_gov_id_number)s,
                %(highest_educ_attain)s, %(schooling_status)s,
                %(elementary_school_name)s, %(als_elementary_school_name)s,
                %(highschool_school_name)s, %(als_secondary_school_name)s,
                %(college_course)s, %(college_school_name)s,
                %(is_registered_voter)s, %(where_registered_voter)s,
                %(where_outside_marilao_voter)s, %(remarks)s,
                %(date_created)s, %(date_modified)s
            )
        """

        household_data = {
            'household_code': household_code,
            'respondent_name': respondent_name,
            'first_name': form_data.get('first_name'),
            'middle_name': form_data.get('middle_name'),
            'last_name': form_data.get('last_name'),
            'household_head_name': form_data.get('household_head_name'),
            'gender': form_data.get('gender'),
            'is_lgbtqia': form_data.get('is_lgbtqia'),
            'birthdate': _parse_date(form_data.get('birthdate')),
            'age': form_data.get('age'),
            'email_address': form_data.get('email_address'),
            'mobile_number': form_data.get('contact_number'),
            'barangay': form_data.get('barangay'),
            'purok_sitio': form_data.get('purok_sitio'),
            'address': form_data.get('complete_address'),
            'latitude': form_data.get('latitude'),
            'longitude': form_data.get('longitude'),
            'ethnicity': form_data.get('ethnicity'),
            'civil_status': form_data.get('civil_status'),
            'religion': form_data.get('religion'),
            'religion_other': form_data.get('religion_other'),
            'valid_gov_id': form_data.get('valid_government_id'),
            'valid_gov_id_other': form_data.get('valid_government_id_other'),
            'valid_gov_id_number': form_data.get('government_id_number'),
            'is_registered_voter': form_data.get('is_registered_voter'),
            'where_registered_voter': form_data.get('where_registered_voter'),
            'where_outside_marilao_voter': form_data.get('where_outside_marilao_voter'),
            'highest_educ_attain': form_data.get('highest_educ_attain'),
            'schooling_status': schooling_status_map.get(form_data.get('schooling_status')),
            'elementary_school_name': form_data.get('elementary_school_name'),
            'als_elementary_school_name': form_data.get('als_elementary_school_name'),
            'highschool_school_name': form_data.get('highschool_school_name'),
            'als_secondary_school_name': form_data.get('als_secondary_school_name'),
            'college_course': form_data.get('college_course'),
            'college_school_name': form_data.get('college_school_name'),
            'remarks': form_data.get('remarks'),
            'date_created': form_data.get('created_at'),
            'date_modified': form_data.get('last_updated'),
        }

        cursor.execute(household_sql, household_data)
        survey_id = cursor.lastrowid
        logger.info(f"Inserted into survey_household with survey_id: {survey_id}")

        # == 2. Insert into related tables using survey_id ==
        logger.info("Inserting into related tables...")

        # survey_device_user
        device_sql = """
            INSERT INTO survey_device_user (
                survey_id, credential_id, user_name, device_id, device_name
            ) VALUES (%s, %s, %s, %s, %s)
        """
        cursor.execute(device_sql, (
            survey_id, form_data.get('credential_id'), form_data.get('user_name'),
            form_data.get('device_id'), form_data.get('device_name')
        ))

        # survey_household_residence
        logger.info("Formatting and inserting into survey_household_residence...")
        years_of_stay_map = {
            '1 buwan': '1_MONTH', '2 buwan': '2_MONTH', '3 buwan': '3_MONTH', '4 buwan': '4_MONTH',
            '5 buwan': '5_MONTH', '6 buwan': '6_MONTH', '7 buwan': '7_MONTH', '8 buwan': '8_MONTH',
            '9 buwan': '9_MONTH', '10 buwan': '10_MONTH', '11 buwan': '11_MONTH',
            '1-5 taon': '1_5_YEARS', '6-10 taon': '6_10_YEARS', 'Higit sa 10 taon': '10_YEARS_UP'
        }
        house_ownership_map = {
            'Sariling pagmamay-ari': 'OWNED', 'Inuupahan': 'RENTED', 'Nakikitira': 'SHARED',
            'Informal settler (ilog, creek, canal, estero)': 'INFORMAL',
            'Informal settler sa lupang hindi pag-aari': 'INFORMAL_UNOWNED_LAND',
            'Iba pa': 'OTHERS'
        }
        house_type_map = {
            'Bungalow': 'BUNGALOW', '2 storey or more': '2_STOREY_MORE',
            'Row house': 'ROW_HOUSE', 'Condominium': 'CONDOMINIUM',
            'Multi-generational': 'MULTI_GENERATIONAL'
        }
        house_material_map = {
            'Kubo': 'KUBO', 'Gawa sa light materials': 'LIGHT_MATERIALS',
            'Gawa sa semento': 'CEMENT', 'Halo-halo': 'HALO_HALO'
        }
        water_source_map = {
            'Gripo': 'GRIPO', 'Poso / deepwell': 'POSO_DEEPWELL',
            'Rasyon ng tubig': 'RASYON', 'Ilog / sapa': 'RIVER',
            'Iba pa': 'OTHERS'
        }

        years_of_stay_db = years_of_stay_map.get(form_data.get('years_in_marilao'))
        house_ownership_db = house_ownership_map.get(form_data.get('housing_tenure'))
        house_type_db = house_type_map.get(form_data.get('house_type'))
        house_material_db = house_material_map.get(form_data.get('house_material'))
        water_source_db = water_source_map.get(form_data.get('water_source'))

        residence_sql = """
            INSERT INTO survey_household_residence (
                survey_id, years_of_stay, house_ownership, house_ownership_other,
                house_type, no_of_rooms, no_of_fire_extinguishers, risk_area,
                toilet_type, house_material, has_electricity, electricity_type, has_water_supply,
                water_source, water_source_other, has_internet
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """
        hazard_prone = form_data.get('hazard_prone', [])
        risk_area = ', '.join(map(str, hazard_prone if isinstance(hazard_prone, list) else [hazard_prone]))
        cursor.execute(residence_sql, (
            survey_id,
            years_of_stay_db,
            house_ownership_db,
            form_data.get('housing_tenure_other'),
            house_type_db,
            form_data.get('number_of_rooms'),
            form_data.get('number_of_fire_extinguishers'),
            risk_area,
            form_data.get('own_toilet'),
            house_material_db,
            form_data.get('have_electricity'),
            form_data.get('electricity_meter_type'),
            form_data.get('have_water_supply'),
            water_source_db,
            form_data.get('water_source_other'),
            form_data.get('have_internet')
        ))

        # survey_household_family
        family_sql = """
            INSERT INTO survey_household_family (
                survey_id, is_household_head, is_family_head, has_spouse, spouse_name, spouse_status,
                children_age_0_3, children_age_4_12, children_age_13_17, children_age_18_above,
                has_pregnancy, has_ofw, has_serious_illness, serious_illness_list,
                serious_illness_other, household_needs, household_needs_other
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """
        serious_illness_types = form_data.get('serious_illness_types', [])
        household_primary_needs = form_data.get('household_primary_needs', [])
        cursor.execute(family_sql, (
            survey_id, form_data.get('is_household_head'), form_data.get('is_family_head'),
            form_data.get('has_spouse'), form_data.get('spouse_name'), form_data.get('spouse_status'),
            form_data.get('children_0_3'), form_data.get('children_4_12'), form_data.get('children_13_17'),
            form_data.get('children_18_up'), form_data.get('is_pregnant'), form_data.get('have_ofw'),
            form_data.get('have_serious_illness'),
            json.dumps(serious_illness_types if isinstance(serious_illness_types, list) else [serious_illness_types]),
            form_data.get('serious_illness_other'),
            json.dumps(household_primary_needs if isinstance(household_primary_needs, list) else [household_primary_needs]),
            form_data.get('household_primary_needs_other')
        ))

        # survey_household_livelihood
        logger.info("Formatting and inserting into survey_household_livelihood...")

        employment_status_map = {
            'Empleyado': 'EMPLOYEE',
            'Walang trabaho': 'NO_JOB',
            'Naghahanap ng trabaho': 'SEARCHING_JOB',
            'Sariling hanapbuhay': 'OWN_LIVELIHOOD',
            'Pagsasaka': 'FARMING',
            'Pangingisda': 'FISHING',
            'Barangay Volunteer': 'BARANGAY_VOLUNTEER',
            'Freelancer': 'FREELANCER',
            'Work from Home': 'WORK_FROM_HOME'
        }
        work_status_map = {
         'Permanente': 'PERMANENT',
         'Kontraktwal': 'CONTRACTUAL'
        }
        work_sector_map = {
            'Pribado': 'PRIVATE',
            'Gobyerno': 'GOVERNMENT'
        }
        monthly_income_map = {
            'Mas mababa sa PhP 5,000': 'BELOW_5000',
            'PhP 5,000-9,999': '5000_9999',
            'PhP 10,000-19,999': '10000_19999',
            'PhP 20,000 at higit pa': '20000_UP'
        }

        employment_status_db = employment_status_map.get(form_data.get('employment_status'))
        work_status_db = work_status_map.get(form_data.get('work_status'))
        work_sector_db = work_sector_map.get(form_data.get('work_location'))
        monthly_income_db = monthly_income_map.get(form_data.get('monthly_income_range'))
        organizations_db = form_data.get('organizations', [])

        livelihood_sql = """
            INSERT INTO survey_household_livelihood (
                survey_id, employment_status, work_status, work_sector, work_position,
                employer_name, employer_address, organizations, organization_other,
                monthly_income_range
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """
        cursor.execute(livelihood_sql, (
            survey_id, employment_status_db, work_status_db, work_sector_db,
            form_data.get('work_position'), form_data.get('employer_name'),
            form_data.get('employer_address'),
            json.dumps(organizations_db if isinstance(organizations_db, list) else [organizations_db]),
            form_data.get('organization_other'),
            monthly_income_db
        ))

        # survey_household_files
        files_sql = """
            INSERT INTO survey_household_files (
                survey_id, selfie_url, capture_id_url, house_picture_url, signature_url
            ) VALUES (%s, %s, %s, %s, %s)
        """
        cursor.execute(files_sql, (
            survey_id,
            form_data.get('capture_selfie_with_id'),
            form_data.get('capture_id'),
            form_data.get('capture_house'),
            form_data.get('signature')
        ))

        # survey_privacy_consents
        consent_sql = "INSERT INTO survey_privacy_consents (survey_id, consented, consented_at) VALUES (%s, %s, %s)"
        cursor.execute(consent_sql, (
            survey_id, _to_bool(form_data.get('privacy_policy_consent')), form_data.get('privacy_policy_consent_at')
        ))

        # survey_submit_payloads
        payload_sql = "INSERT INTO survey_submit_payloads (survey_id, payload_json) VALUES (%s, %s)"
        cursor.execute(payload_sql, (survey_id, json.dumps(form_data)))

        # survey_household_members (Loop)
        members = form_data.get('family_members', [])
        if members:
            logger.info(f"Inserting {len(members)} family members.")
            member_sql = """
                INSERT INTO survey_household_members (
                    survey_id,
                    first_name, middle_name, last_name, suffix,
                    birthdate, age,
                    gender, is_lgbtqia,
                    is_household_head, is_family_head,
                    relationship_to_household_head, relationship_to_household_head_other,
                    email_address, mobile_number,
                    civil_status, birth_place, citizenship, ethnicity, religion, religion_other,
                    valid_gov_id, valid_gov_id_other, valid_gov_id_number, occupation,
                    highest_educ_attain, schooling_status,
                    elementary_school_name, als_elementary_school_name,
                    highschool_school_name, als_secondary_school_name,
                    college_course, college_school_name,
                    is_registered_voter, where_registered_voter, where_outside_marilao_voter
                ) VALUES (%s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s, %s,
                %s, %s, %s, %s, %s, %s, %s)
            """

            member_livelihood_sql = """
                INSERT INTO survey_member_livelihood (
                    member_id, employment_status, organizations, organization_other,
                    monthly_income_range
                ) VALUES (%s, %s, %s, %s, %s)
            """

            member_sector_sql = """
                INSERT INTO survey_member_sectors (
                    member_id, sector_name, sector_name_other, is_registered, id_number
                ) VALUES (%s, %s, %s, %s, %s)
            """

            for member in members:
                cursor.execute(member_sql, (
                    survey_id,
                    member.get('first_name'),
                    member.get('middle_name'),
                    member.get('last_name'),
                    member.get('suffix'),
                    _parse_date(member.get('birthdate')),
                    member.get('age'),
                    member.get('gender'),
                    member.get('is_lgbtqia'),
                    _to_bool(member.get('is_household_head')),
                    _to_bool(member.get('is_family_head')),
                    member.get('relationship_with_hh'),
                    member.get('relationship_with_hh_other'),
                    member.get('email_address'),
                    member.get('mobile_number'),
                    member.get('civil_status'),
                    member.get('birth_place'),
                    member.get('citizenship'),
                    member.get('ethnicity'),
                    member.get('religion'),
                    member.get('religion_other'),
                    member.get('valid_gov_id'),
                    member.get('valid_government_id_other'),
                    member.get('government_id_number'),
                    member.get('occupation'),
                    member.get('highest_educ_attain'),
                    schooling_status_map.get(member.get('schooling_status')),
                    member.get('elementary_school_name'),
                    member.get('als_elementary_school_name'),
                    member.get('highschool_school_name'),
                    member.get('als_secondary_school_name'),
                    member.get('college_course'),
                    member.get('college_school_name'),
                    member.get('is_registered_voter'),
                    member.get('where_registered_voter'),
                    member.get('where_outside_marilao_voter'),
                ))
                db_member_id = cursor.lastrowid

                # Insert member livelihood
                member_organizations_db = member.get('organizations', [])
                member_monthly_income_db = monthly_income_map.get(member.get('monthly_income_range'))
                cursor.execute(member_livelihood_sql, (
                    db_member_id,
                    employment_status_map.get(member.get('employment_status')),
                    json.dumps(member_organizations_db if isinstance(member_organizations_db, list) else [member_organizations_db]),
                    member.get('organization_other'),
                    member_monthly_income_db
                ))

                # Insert member sector
                if member.get('primary_sector'):
                    cursor.execute(member_sector_sql, (
                        db_member_id,
                        member.get('primary_sector'),
                        member.get('primary_sector_other'),
                        _to_bool(member.get('sector_registered')),
                        member.get('sector_id_number')
                    ))

        # survey_household_skilled_worker (Loop)
        skills = form_data.get('skilled_worker_types', [])
        if skills:
            logger.info(f"Inserting {len(skills)} skills.")
            skill_sql = "INSERT INTO survey_household_skilled_worker (survey_id, skill_name, other_skill) VALUES (%s, %s, %s)"
            for skill in skills:
                other_skill = form_data.get('skilled_worker_other') if skill == 'Iba pa' else None
                cursor.execute(skill_sql, (survey_id, skill, other_skill))

        # survey_household_sectors
        if form_data.get('primary_sector'):
            logger.info("Inserting household sector.")
            sector_sql = "INSERT INTO survey_household_sectors (survey_id, sector_name, sector_name_other, is_registered, id_number) VALUES (%s, %s, %s, %s, %s)"
            cursor.execute(sector_sql, (
                survey_id,
                form_data.get('primary_sector'), form_data.get('primary_sector_other'),
                _to_bool(form_data.get('sector_registered')), form_data.get('sector_id_number')
            ))

        # survey_household_aid (Loop)
        aids = form_data.get('government_aid_types', [])
        if aids:
            logger.info(f"Inserting {len(aids)} government aids.")
            aid_sql = "INSERT INTO survey_household_aid (survey_id, aid_name, aid_other) VALUES (%s, %s, %s)"
            for aid in aids:
                other_aid = form_data.get('government_aid_other') if aid == 'Iba pa' else None
                cursor.execute(aid_sql, (survey_id, aid, other_aid))

        db_conn.commit()
        logger.info("Transaction committed successfully.")
        return {'status': 'success', 'message': 'Survey profiling data inserted successfully.', 'survey_id': survey_id}

    except Exception as e:
        db_conn.rollback()
        logger.error(f"Transaction rolled back due to an error: {e}")
        logger.error(f"Failed to insert survey profiling data: {e}")
        return {'status': 'error', 'message': str(e)}
    finally:
        logger.info("Closing database cursor.")
        cursor.close()

def handle_login(db_conn, params):
    logger.info("Starting handle_login function.")
    cursor = db_conn.cursor()
    try:
        username = params.get('username')
        pin_code = params.get('pin_code')

        if not username or not pin_code:
            return json_response({
                "status": False,
                "message": "Username and PIN code are required."
            }, status=200)

        query = """
            SELECT id, username, name, reference_number, email, tablet_assigned
            FROM analytics_app_surveycredential
            WHERE username=%s AND pin_code=%s
            LIMIT 1
        """
        cursor.execute(query, (username, pin_code))
        user = cursor.fetchone()

        if not user:
            logger.warning(f"Login failed for user: {username}")
            return json_response({
                "status": False,
                "message": "Invalid username or PIN code."
            }, status=200)

        logger.info(f"Login successful for user: {username}")
        return json_response({
            "status": True,
            "message": "Login successful.",
            "data": user,
        }, status=200)

    except Exception as e:
        logger.error(f"Error during login: {e}")
        return json_response({
            "status": False,
            "message": str(e)
        }, status=500)
    finally:
        logger.info("Closing database cursor for login.")
        cursor.close()

def lambda_handler(event, context):
    logger.info("Lambda handler started.")
    # logger.info(f"Received event: {event}")

    try:
        content_type = event['headers'].get('Content-Type') or event['headers'].get('content-type', '')
        logger.info(f"Content-Type: {content_type}")

        if 'multipart/form-data' not in content_type:
            logger.warning("Invalid content type.")
            return {
                'statusCode': 400,
                'body': json.dumps({'status': 'error', 'message': 'Invalid content type. Expected multipart/form-data.'})
            }

        body = base64.b64decode(event['body'])
        multipart_data = decoder.MultipartDecoder(body, content_type)

        params = {}
        for part in multipart_data.parts:
            disposition = part.headers.get(b'Content-Disposition', b'').decode('utf-8')
            if 'name=' in disposition:
                name = disposition.split('name="')[1].split('"')[0]
                params[name] = part.text

        logger.info(f"Parsed params: {params.keys()}")

        endpoint = params.get('endpoint')
        logger.info(f"Endpoint: {endpoint}")

        db_name = params.get('db_name')
        if not db_name:
            logger.error("db_name is missing from the request.")
            return {
                'statusCode': 400,
                'body': json.dumps({'status': 'error', 'message': 'db_name is missing from the request.'})
            }

        form_data = None
        if endpoint in ['insert_survey_profiling', 'refuse_survey_submit']:
            form_data_json = params.get('form_data')
            if not form_data_json:
                logger.error("form_data is missing from the request.")
                raise ValueError("form_data is missing from the request.")
            form_data = json.loads(form_data_json)
            logger.info("Form data JSON parsed successfully.")

        db_conn = None
        try:
            db_conn = get_db_connection(db_name)

            if endpoint == 'insert_survey_profiling':
                result = insert_survey_profiling(db_conn, form_data)
            elif endpoint == 'refuse_survey_submit':
                result = handle_refuse_survey_submit(db_conn, form_data)
            elif endpoint == 'login':
                return handle_login(db_conn, params)
            else:
                logger.warning(f"Endpoint not found: {endpoint}")
                return {
                    'statusCode': 404,
                    'body': json.dumps({'status': 'error', 'message': f'Endpoint "{endpoint}" not found.'})
                }

            status_code = 200 if result.get('status') == 'success' else 500
            logger.info(f"Request processed with status {status_code}. Result: {result}")
            return {
                'statusCode': status_code,
                'body': json.dumps(result)
            }

        finally:
            if db_conn:
                logger.info("Closing database connection from handler.")
                db_conn.close()

    except Exception as e:
        logger.error(f"An unhandled exception occurred: {e}")
        return {
            'statusCode': 500,
            'body': json.dumps({'status': 'error', 'message': f'An error occurred: {str(e)}'})
        }
