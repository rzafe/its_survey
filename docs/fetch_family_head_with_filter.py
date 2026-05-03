def fetch_family_head_with_filter(cursor, data):
    try:
        barangay = data.get("barangay")

        sql = """
            SELECT
                sh.id,
                sh.household_code,
                sh.respondent_name,

                -- First Name
                CASE
                    WHEN shf.is_family_head = TRUE THEN sh.first_name
                    WHEN shm.is_family_head = TRUE THEN shm.first_name
                END AS firstname,

                -- Middle Name
                CASE
                    WHEN shf.is_family_head = TRUE THEN sh.middle_name
                    WHEN shm.is_family_head = TRUE THEN shm.middle_name
                END AS middlename,

                -- Last Name
                CASE
                    WHEN shf.is_family_head = TRUE THEN sh.last_name
                    WHEN shm.is_family_head = TRUE THEN shm.last_name
                END AS lastname,

                -- Gender
                CASE
                    WHEN shf.is_family_head = TRUE THEN sh.gender
                    WHEN shm.is_family_head = TRUE THEN shm.gender
                END AS gender,

                -- Birthdate
                CASE
                    WHEN shf.is_family_head = TRUE THEN sh.birthdate
                    WHEN shm.is_family_head = TRUE THEN shm.birthdate
                END AS birthdate,

                -- Voters (head)
                CASE
                    WHEN shf.is_family_head = TRUE THEN sh.is_registered_voter
                    WHEN shm.is_family_head = TRUE THEN shm.is_registered_voter
                END as is_registered_voter,

                sh.address,
                sh.purok_sitio,
                sh.barangay,

                -- Fallback: one registered voter member when head is not a registered voter
                CASE
                    WHEN (CASE
                            WHEN shf.is_family_head = TRUE THEN sh.is_registered_voter
                            WHEN shm.is_family_head = TRUE THEN shm.is_registered_voter
                          END) = 'OO' THEN NULL
                    ELSE (
                        SELECT TRIM(CONCAT_WS(' ',
                                    shm2.first_name,
                                    shm2.middle_name,
                                    shm2.last_name,
                                    shm2.suffix))
                        FROM survey_household_members shm2
                        WHERE shm2.survey_id = sh.id
                          AND shm2.is_registered_voter = 'OO'
                        ORDER BY shm2.id
                        LIMIT 1
                    )
                END AS member_fullname,

                CASE
                    WHEN (CASE
                            WHEN shf.is_family_head = TRUE THEN sh.is_registered_voter
                            WHEN shm.is_family_head = TRUE THEN shm.is_registered_voter
                          END) = 'OO' THEN NULL
                    ELSE (
                        SELECT shm2.is_registered_voter
                        FROM survey_household_members shm2
                        WHERE shm2.survey_id = sh.id
                          AND shm2.is_registered_voter = 'OO'
                        ORDER BY shm2.id
                        LIMIT 1
                    )
                END AS member_is_registered_voter

            FROM survey_household sh

            LEFT JOIN survey_household_family shf
                ON sh.id = shf.survey_id
                AND shf.is_family_head = TRUE

            LEFT JOIN survey_household_members shm
                ON sh.id = shm.survey_id
                AND shm.is_family_head = TRUE
                AND shf.id IS NULL   -- fallback if no family head in shf
        """

        params = []

        if barangay:
            sql += " WHERE sh.barangay = %s"
            params.append(barangay)

        sql += " ORDER BY sh.id"

        cursor.execute(sql, params)
        rows = cursor.fetchall()

        if not rows:
            return json_response({
                "status": True,
                "message": "No Data",
                "data": []
            }, status=200)

        result = []
        for row in rows:
            result.append({
                "id": row.get("id"),
                "household_code": row.get("household_code"),
                "respondent_name": row.get("respondent_name"),
                "firstname": row.get("firstname"),
                "middlename": row.get("middlename"),
                "lastname": row.get("lastname"),
                "gender": row.get("gender"),
                "birthdate": row.get("birthdate"),
                "is_registered_voter": row.get("is_registered_voter"),
                "address": row.get("address"),
                "purok_sitio": row.get("purok_sitio"),
                "barangay": row.get("barangay"),
                "member_fullname": row.get("member_fullname"),
                "member_is_registered_voter": row.get("member_is_registered_voter")
            })

        return json_response({
            "status": True,
            "message": "Success",
            "data": convert_datetime(result)
        }, status=200)

    except Exception as error:
        print(f"Error processing request: {str(error)}")
        return json_response({
            "status": False,
            "message": "Internal Server Error"
        }, status=500)

    finally:
        cursor.close()
