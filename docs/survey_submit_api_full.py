import base64
import json
import logging
import os
from datetime import date, datetime, timedelta

import pymysql
from pymysql.cursors import DictCursor
from requests_toolbelt.multipart import decoder

logger = logging.getLogger()
logger.setLevel(logging.INFO)

_TABLE_COL_CACHE = {}
_TABLE_EXISTS_CACHE = {}


def json_response(data, status=200):
    return {
        "statusCode": status,
        "body": json.dumps(data, default=str),
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "*",
            "Access-Control-Allow-Methods": "OPTIONS,GET,POST",
        },
    }


def _get_header(headers: dict, name: str) -> str:
    if not headers:
        return ""
    for k, v in headers.items():
        if isinstance(k, str) and k.lower() == name.lower():
            return v or ""
    return ""


def _sanitize(v):
    if v is None:
        return None
    if isinstance(v, str):
        s = v.strip()
        if not s or s.lower() in ("none", "null", "n/a"):
            return None
        return s
    if isinstance(v, (datetime, date)):
        return v.strftime("%Y-%m-%d")
    return v


def _to_bool(v):
    if v is None:
        return None
    if isinstance(v, bool):
        return 1 if v else 0
    if isinstance(v, (int, float)):
        return 1 if int(v) != 0 else 0
    if isinstance(v, str):
        s = v.strip().lower()
        if s in ("1", "true", "yes", "oo", "meron", "y"):
            return 1
        if s in ("0", "false", "no", "hindi", "wala", "hindi pa", "n"):
            return 0
    return None


def _to_int(v, default=None):
    if v is None:
        return default
    if isinstance(v, int):
        return v
    if isinstance(v, float):
        return int(v)
    if isinstance(v, str):
        s = v.strip()
        if not s:
            return default
        try:
            return int(float(s))
        except Exception:
            return default
    return default


def _to_decimal(v):
    if v is None:
        return None
    if isinstance(v, (int, float)):
        return float(v)
    if isinstance(v, str):
        s = v.strip().replace(",", "")
        if not s:
            return None
        try:
            return float(s)
        except Exception:
            return None
    return None


def _to_yyyy_mm_dd(v):
    if not v:
        return None
    if isinstance(v, (datetime, date)):
        return v.strftime("%Y-%m-%d")
    if isinstance(v, str):
        s = v.strip()
        if not s:
            return None
        try:
            return datetime.fromisoformat(s.replace("Z", "+00:00")).strftime("%Y-%m-%d")
        except Exception:
            pass
        for fmt in ("%m/%d/%Y", "%d/%m/%Y", "%Y-%m-%d"):
            try:
                return datetime.strptime(s, fmt).strftime("%Y-%m-%d")
            except Exception:
                pass
    return None


def _to_yyyy_mm_dd_hh_mm_ss(v):
    if not v:
        return None
    if isinstance(v, datetime):
        return v.strftime("%Y-%m-%d %H:%M:%S")
    if isinstance(v, date):
        return datetime(v.year, v.month, v.day).strftime("%Y-%m-%d %H:%M:%S")
    if isinstance(v, str):
        s = v.strip()
        if not s:
            return None
        try:
            return datetime.fromisoformat(s.replace("Z", "+00:00")).strftime("%Y-%m-%d %H:%M:%S")
        except Exception:
            return None
    return None


def _norm(v):
    return str(v).strip().upper() if v is not None else ""


def _as_list(v):
    if v is None:
        return []
    if isinstance(v, list):
        return v
    if isinstance(v, (tuple, set)):
        return list(v)
    if isinstance(v, str):
        s = v.strip()
        if not s:
            return []
        if s.startswith("[") and s.endswith("]"):
            try:
                parsed = json.loads(s)
                if isinstance(parsed, list):
                    return parsed
            except Exception:
                pass
        if "," in s:
            return [x.strip() for x in s.split(",") if x.strip()]
        return [s]
    return [v]


def _as_unique_names(v):
    out = []
    seen = set()
    for item in _as_list(v):
        parts = [item]
        if isinstance(item, str):
            parts = item.replace("\n", ",").replace(";", ",").split(",")
        for part in parts:
            sv = _sanitize(part)
            if not sv:
                continue
            key = _norm(sv)
            if key in seen:
                continue
            seen.add(key)
            out.append(sv)
    return out


def _map_enum(value, mapping):
    sv = _sanitize(value)
    if not sv:
        return None
    if sv in mapping.values():
        return sv
    return mapping.get(_norm(sv))


def _map_set(values, mapping):
    out = []
    for item in _as_list(values):
        mv = _map_enum(item, mapping)
        if mv and mv not in out:
            out.append(mv)
    return ",".join(out) if out else None


def _normalize_highest_educ_attain(value):
    s = _sanitize(value)
    if not s:
        return None

    key = " ".join(_norm(s).replace("_", " ").replace("-", " ").split())
    if key.startswith("IBA PA"):
        return "Iba pa"
    if key.startswith("OTHER") or key.startswith("OTHERS"):
        return "Iba pa"
    mapping = {
        "NO FORMAL EDUCATION": "No Formal Education",
        "NO FORMAL": "No Formal Education",
        "ELEMENTARY LEVEL": "Elementary Level",
        "ELEMENTARY GRADUATE": "Elementary Graduate",
        "ALS ELEMENTARY LEVEL": "ALS Elementary Level",
        "ALS ELEMENTARY PASSER": "ALS Elementary Passer",
        "HIGH SCHOOL LEVEL": "High School Level",
        "HIGHSCHOOL LEVEL": "High School Level",
        "HIGH SCHOOL GRADUATE": "High School Graduate",
        "HIGHSCHOOL GRADUATE": "High School Graduate",
        "ALS SECONDARY LEVEL": "ALS Secondary Level",
        "ALS SECONDARY PASSER": "ALS Secondary Passer",
        "VOCATIONAL GRADUATE": "Vocational Graduate",
        "VOCATIONAL": "Vocational Graduate",
        "COLLEGE LEVEL": "College Level",
        "COLLEGE UNDERGRAD": "College Level",
        "COLLEGE GRADUATE": "College Graduate",
        "BACHELORS DEGREE": "College Graduate",
        "MASTERAL LEVEL": "Masters Level",
        "MASTERS LEVEL": "Masters Level",
        "MASTERAL GRADUATE": "Masters Graduate",
        "MASTERS GRADUATE": "Masters Graduate",
        "DOCTORATE LEVEL": "Doctorate Level",
        "DOCTORATE GRADUATE": "Doctorate Graduate",
    }
    return mapping.get(key, s)


def _normalize_primary_sector(value):
    s = _sanitize(value)
    if not s:
        return None

    key = " ".join(_norm(s).replace("_", " ").replace("-", " ").split())
    mapping = {
        "WALA": "WALA",
        "NONE": "WALA",
        "4PS": "4Ps",
        "SENIOR CITIZEN": "Senior Citizen",
        "SOLO PARENT": "Solo Parent",
        "PWD": "PWD",
        "OFW": "OFW",
        "FISHERFOLK": "Fisherfolk",
        "FARMER": "Farmer",
        "LGBTQIA+": "LGBTQIA+",
        "LGBTQIA": "LGBTQIA+",
        "LGBTQIA PLUS": "LGBTQIA+",
        "TODA": "TODA",
        "INDIGENOUS PEOPLE": "Indigenous People",
        "INDIGENOUS PEOPLES": "Indigenous People",
        "IBA PA": "Iba pa",
        "OTHER": "Iba pa",
        "OTHERS": "Iba pa",
    }
    return mapping.get(key, s)


def _table_exists(cursor, table):
    if table in _TABLE_EXISTS_CACHE:
        return _TABLE_EXISTS_CACHE[table]
    cursor.execute("SHOW TABLES LIKE %s", (table,))
    exists = cursor.fetchone() is not None
    _TABLE_EXISTS_CACHE[table] = exists
    return exists


def _table_columns(cursor, table):
    if table in _TABLE_COL_CACHE:
        return _TABLE_COL_CACHE[table]
    cursor.execute(f"SHOW COLUMNS FROM `{table}`")
    cols = {r["Field"] for r in (cursor.fetchall() or [])}
    _TABLE_COL_CACHE[table] = cols
    return cols


def _filter_to_columns(cursor, table, row):
    if not _table_exists(cursor, table):
        return {}
    cols = _table_columns(cursor, table)
    out = {}
    for k, v in (row or {}).items():
        vv = _sanitize(v)
        if vv is None:
            continue
        if k in cols:
            out[k] = vv
    return out


def _insert_dynamic(cursor, table, row):
    row = _filter_to_columns(cursor, table, row)
    if not row:
        raise ValueError(f"No valid fields for {table}")
    cols = list(row.keys())
    vals = [row[c] for c in cols]
    sql = f"INSERT INTO `{table}` ({', '.join([f'`{c}`' for c in cols])}) VALUES ({', '.join(['%s'] * len(cols))})"
    cursor.execute(sql, vals)
    return cursor.lastrowid


def _replace_1to1(cursor, table, key_col, key_val, row):
    if not _table_exists(cursor, table):
        return
    if key_col not in _table_columns(cursor, table):
        return
    row = dict(row or {})
    row[key_col] = key_val
    row = _filter_to_columns(cursor, table, row)
    if not row:
        return
    cursor.execute(f"DELETE FROM `{table}` WHERE `{key_col}`=%s", (key_val,))
    _insert_dynamic(cursor, table, row)


def _insert_many(cursor, table, rows):
    if not _table_exists(cursor, table):
        return []
    ids = []
    for row in rows or []:
        if not isinstance(row, dict):
            continue
        try:
            ids.append(_insert_dynamic(cursor, table, row))
        except Exception:
            continue
    return ids


def _first_non_empty(*values):
    for v in values:
        sv = _sanitize(v)
        if sv is not None:
            return sv
    return None


def _build_full_name(data):
    if not isinstance(data, dict):
        return None
    return _first_non_empty(
        data.get("full_name"),
        data.get("name"),
        " ".join(
            x
            for x in [data.get("first_name"), data.get("middle_name"), data.get("last_name")]
            if _sanitize(x)
        ),
    )


def _normalize_relationship(value, other_value=None):
    relationship = _first_non_empty(value)
    if relationship and _norm(relationship) in ("IBA PA", "IBA", "OTHER", "OTHERS"):
        relationship = _first_non_empty(other_value, relationship)
    return relationship


def _generate_family_id():
    return f"FAM-{datetime.utcnow().strftime('%Y%m%d')}-{os.urandom(4).hex().upper()}"


def _prepare_submit_profiling_list_item(form, shared_family_id=None):
    prepared = dict(form or {})

    # submit_profiling_list should accept payloads without nested family_members.
    members = [m for m in _as_list(prepared.get("family_members")) if isinstance(m, dict)]
    prepared["family_members"] = members

    normalized_family_id = _sanitize(shared_family_id) or _sanitize(prepared.get("family_id"))
    if normalized_family_id:
        prepared["family_id"] = normalized_family_id

    # If this item has no nested family members, default respondent head flags
    # so Step 2 household-head constraints can still pass.
    if not members:
        if _to_bool(prepared.get("is_household_head")) is None:
            prepared["is_household_head"] = "Oo"
        if _to_bool(prepared.get("is_family_head")) is None:
            prepared["is_family_head"] = "Oo"

    relationship = _normalize_relationship(
        prepared.get("respondent_relationship") or prepared.get("relationship"),
        prepared.get("respondent_relationship_other"),
    )
    if not _sanitize(relationship):
        prepared["respondent_relationship"] = "Family Member"
        prepared["relationship"] = "Family Member"

    return prepared


def _upsert_member_row(cursor, table, member_id, row):
    if not _table_exists(cursor, table):
        return

    cols = _table_columns(cursor, table)
    key_col = "member_id" if "member_id" in cols else ("household_member_id" if "household_member_id" in cols else None)

    if key_col:
        _replace_1to1(cursor, table, key_col, member_id, row)
        return

    fallback = dict(row or {})
    fallback["member_id"] = member_id
    fallback = _filter_to_columns(cursor, table, fallback)
    if not fallback:
        return
    try:
        _insert_dynamic(cursor, table, fallback)
    except Exception:
        return


def _code_token(value, length=2):
    raw = str(value or "").upper()
    cleaned = "".join(ch if ch.isalnum() else " " for ch in raw)
    parts = [p for p in cleaned.split() if p]
    if not parts:
        return "X" * length

    initials = "".join(p[0] for p in parts)
    base = initials if len(initials) >= length else "".join(parts)
    base = "".join(ch for ch in base if ch.isalnum())
    if not base:
        return "X" * length
    return (base + ("X" * length))[:length]


def _household_code_exists(cursor, code):
    if not code:
        return False
    cursor.execute("SELECT 1 FROM households WHERE household_code=%s LIMIT 1", (code,))
    return cursor.fetchone() is not None


def _generate_household_code(cursor, form):
    date_part = datetime.utcnow().strftime("%Y%m%d")
    loc_part = "".join(
        [
            _code_token(form.get("region"), 2),
            _code_token(form.get("province"), 2),
            _code_token(form.get("municipality"), 2),
            _code_token(form.get("barangay"), 2),
        ]
    )

    for _ in range(30):
        suffix = os.urandom(3).hex().upper()  # 6 chars
        code = f"HH-{date_part}-{loc_part}-{suffix}"
        if not _household_code_exists(cursor, code):
            return code

    fallback = datetime.utcnow().strftime("%H%M%S%f")[-8:]
    code = f"HH-{date_part}-{loc_part}-{fallback}"
    if not _household_code_exists(cursor, code):
        return code

    return f"HH-{date_part}-{os.urandom(6).hex().upper()}"


def get_db_connection(db_name: str):
    return pymysql.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=db_name,
        charset="utf8mb4",
        autocommit=False,
        cursorclass=DictCursor,
        connect_timeout=10,
        read_timeout=30,
        write_timeout=30,
    )


def check_token(token: str, db_name: str):
    try:
        full_token = token[13:] if token else ""
        connection = get_db_connection(db_name)
        with connection.cursor() as cursor:
            cursor.execute("SELECT value FROM app_user_operations_tbl WHERE value_type=%s", ("token",))
            rows = cursor.fetchall() or []
            for row in rows:
                if full_token == row.get("value"):
                    return connection
        connection.close()
    except Exception:
        logger.exception("Token validation error")
    return False


def _parse_fields(event):
    headers = event.get("headers", {}) or {}
    content_type = _get_header(headers, "content-type")
    raw_body = event.get("body", "") or ""

    if event.get("isBase64Encoded"):
        try:
            body = base64.b64decode(raw_body)
        except Exception:
            return None, json_response({"status": False, "message": "Invalid base64 body"}, 400)
    else:
        body = raw_body.encode() if isinstance(raw_body, str) else (raw_body or b"")

    ctype = (content_type or "").lower()
    if "application/json" in ctype:
        try:
            data = json.loads(body.decode("utf-8", errors="ignore") or "{}")
            if not isinstance(data, dict):
                return None, json_response({"status": False, "message": "JSON body must be object"}, 400)
            return data, None
        except Exception:
            return None, json_response({"status": False, "message": "Invalid JSON"}, 400)

    if "multipart/form-data" in ctype:
        try:
            mp = decoder.MultipartDecoder(body, content_type)
        except Exception:
            return None, json_response({"status": False, "message": "Invalid multipart/form-data"}, 400)
        data = {}
        for part in mp.parts:
            cd = part.headers.get(b"Content-Disposition", b"").decode(errors="ignore")
            if 'name="' not in cd:
                continue
            field_name = cd.split('name="')[1].split('"')[0]
            if 'filename="' in cd:
                continue
            data[field_name] = part.content.decode(errors="ignore").strip()
        return data, None

    return None, json_response({"status": False, "message": "Unsupported content-type"}, 400)


# strict field -> enum code mappings
ENUM_MAP = {
    "religion": {
        "ROMAN CATHOLIC": "ROMAN CATHOLIC",
        "IGLESIA NI CRISTO": "IGLESIA NI CRISTO",
        "ISLAM": "ISLAM",
        "PROTESTANT": "PROTESTANT",
        "EVANGELICAL / BORN AGAIN": "EVANGELICAL / BORN AGAIN",
        "SEVENTH-DAY ADVENTIST": "SEVENTH-DAY ADVENTIST",
        "SEVENTH DAY ADVENTIST": "SEVENTH-DAY ADVENTIST",
        "JEHOVAH'S WITNESSES": "JEHOVAH'S WITNESSES",
        "JEHOVAHS WITNESSES": "JEHOVAH'S WITNESSES",
        "AGLIPAYAN": "AGLIPAYAN",
        "NONE": "NONE",
        "OTHERS": "OTHERS",
    },
    "years_in_residence": {
        "1 BUWAN": "1_MONTH",
        "2 BUWAN": "2_MONTHS",
        "3 BUWAN": "3_MONTHS",
        "4 BUWAN": "4_MONTHS",
        "5 BUWAN": "5_MONTHS",
        "6 BUWAN": "6_MONTHS",
        "7 BUWAN": "7_MONTHS",
        "8 BUWAN": "8_MONTHS",
        "9 BUWAN": "9_MONTHS",
        "10 BUWAN": "10_MONTHS",
        "11 BUWAN": "11_MONTHS",
        "1-5 TAON": "1_5_YEARS",
        "6-10 TAON": "6_10_YEARS",
        "HIGIT SA 10 TAON": "OVER_10_YEARS",
        # Backward compatibility for older mobile payloads.
        "5 BUWAN PABABA": "LESS_5_MONTHS",
        "6 - 11 BUWAN": "6_11_MONTHS",
    },
    "housing_tenure": {
        "SARILING PAGMAMAY-ARI": "OWNED",
        "INUUPAHAN": "RENTED",
        "NAKIKITIRA": "SHARED",
        "INFORMAL SETTLER (ILOG, CREEK, CANAL, ESTERO)": "INFORMAL",
        "INFORMAL SETTLER SA LUPANG HINDI PAG-AARI": "INFORMAL_UNOWNED_LAND",
        "IBA PA": "OTHERS",
    },
    "house_type": {
        "BUNGALOW": "BUNGALOW",
        "2 STOREY O HIGIT PA": "2_STOREY",
        "ROW HOUSE": "ROW_HOUSE",
        "CONDOMINIUM": "CONDO",
        "MULTI-GENERATIONAL": "MULTI_GENERATIONAL",
    },
    "where_house_made": {
        "KUBO": "KUBO",
        "GAWA SA LIGHT MATERIALS": "LIGHT_MATERIALS",
        "GAWA SA SEMENTO": "CONCRETE",
    },
    "electricity_source": {
        "ELECTRIC COMPANY": "COMPANY",
        "GENERATOR": "GENERATOR",
        "SOLAR": "SOLAR",
        "BATTERY": "BATTERY",
        "BATERYA": "BATTERY",
        "IBA PA": "OTHERS",
        "OTHER": "OTHERS",
        "OTHERS": "OTHERS",
    },
    "electric_company_meter_type": {
        "MAIN METER": "MAIN_METER",
        "SUBMETER": "SUBMETER",
        "SUB METER": "SUBMETER",
    },
    "source_cook": {
        "ULING/KAHOY": "WOOD_CHARCOAL",
        "GAAS": "GAS",
        "LPG": "LPG",
        "KURYENTE": "ELECTRIC",
    },
    "internet_reason": {
        "SARILING PRIVATE INTERNET PROVIDER": "PRIVATE_PROVIDER",
        "MOBILE DATA": "MOBILE",
    },
    "waste_method": {
        "KINOKOLEKTA NG TRAK NG BASURA": "TRUCK_COLLECTION",
        "SINUSUNOG (SIGA)": "BURNING",
        "BINABAON SA LUPA": "BURIED",
        "TINATAPON SA ILOG O ESTERO": "DUMP_RIVER",
        "IBA PA": "OTHERS",
    },
    "waste_frequency": {
        "ISANG BESES KADA LINGGO": "WEEKLY_ONCE",
        "2-3 BESES KADA LINGGO": "WEEKLY_2_3",
        "ARAW-ARAW": "DAILY",
    },
    "co_residence_status": {
        "WALA, PAMILYA LAMANG NAMIN": "NONE_FAMILY_ONLY",
        "MAY KASAMANG KAMAG-ANAK O IBANG PAMILYA": "WITH_RELATIVES_OR_OTHER_FAMILY",
        "MAY KASAMANG HINDI KAPAMILYA": "WITH_NON_FAMILY_MEMBER",
    },
    "spouse_status": {
        "KASAL": "MARRIED",
        "HINDI KASAL": "NOT_MARRIED",
        "KINAKASAMA / LIVE-IN": "LIVE_IN",
        "COMMON-LAW WIFE/HUSBAND": "COMMON_LAW",
    },
    "ofw_relationship_family": {
        "MAGULANG": "MAGULANG",
        "KAPATID": "KAPATID",
        "ASAWA": "ASAWA",
        "ANAK": "ANAK",
    },
    "ofw_relationship_table": {
        "MAGULANG": "PARENT",
        "KAPATID": "SIBLING",
        "ASAWA": "SPOUSE",
        "ANAK": "CHILD",
    },
    "work_type": {
        "PERMANENTE": "PERMANENT",
        "KONTRAKTWAL": "CONTRACT",
    },
    "work_location": {
        "PRIBADO": "PRIVATE",
        "GOBYERNO": "GOVERNMENT",
    },
    "skilled_worker_type": {
        "ELECTRICIAN": "ELECTRICIAN",
        "PLUMBER": "PLUMBER",
        "WELDER": "WELDER",
        "CARPENTER": "CARPENTER",
        "MASON": "MASON",
        "HEAVY EQUIPMENT OPERATOR": "HEAVY EQUIPMENT OPERATOR",
        "HVAC TECHNICIAN": "HVAC TECHNICIAN",
        "AUTOMOTIVE MECHANIC": "AUTOMOTIVE MECHANIC",
        "IBA PA": "OTHER",
    },
    "national_competency": {
        "SMAW NC1": "SMAW NC1",
        "EIM NC1": "EIM NC1",
        "IBA PA": "OTHER",
    },
    "monthly_income_range": {
        "MABABA SA PHP 5,000": "BELOW_5000",
        "PHP 5,000 - 9,999": "5000_9999",
        "PHP 10,000 - 19,999": "10000_19999",
        "PHP 20,000 – 29,999": "20000_UP",
        "PHP 20,000 - 29,999": "20000_UP",
        "PHP 30,000 – 39,999": "20000_UP",
        "PHP 30,000 - 39,999": "20000_UP",
        "PHP 40,000 – 49,999": "20000_UP",
        "PHP 40,000 - 49,999": "20000_UP",
        "PHP 50,000 AT HIGIT PA": "20000_UP",
    },
    "source_food": {
        "BUMIBILI SA PALENGKE": "MARKET",
        "BUMIBILI SA GROCERY": "GROCERY",
        "SARILING TANIM/ALAGANG HAYOP": "OWN_PRODUCE",
        "AYUDA": "AID",
        "IBA PA": "OTHER",
    },
    "served_frequency": {
        "MADALAS": "OFTEN",
        "MINSAN": "SOMETIMES",
        "BIHIRA": "RARELY",
    },
    "source_water_drinking": {
        "POSO/DEEP WELL": "DEEPWELL",
        "POSO/DEEPWELL": "DEEPWELL",
        "SARILING GRIPO": "TAP",
        "MINERAL WATER": "MINERAL",
    },
    "how_often_consult": {
        "MINSAN SA 3 BUWAN": "Q3_MONTHS",
        "MINSAN SA 6 NA BUWAN": "Q6_MONTHS",
        "MINSAN SA 1 TAON": "YEARLY",
        "KAPAG KAILANGAN LAMANG": "AS_NEEDED",
        "HINDI NAGPAPATINGIN SA DOKTOR": "NEVER",
    },
    "where_consult": {
        "BARANGAY HEALTH CENTER": "BHC",
        "PRIBADONG KLINIKA SA MARILAO": "PRIVATE_HOSPITAL",
        "PAMPUBLIKONG OSPITAL": "BHC_OUTSIDE",
        "PRIBADONG OSPITAL SA MARILAO": "PRIVATE_HOSPITAL",
        "IBA PA": "OTHER",
        "BARANGAY HEALTH CENTER IN MARILAO": "BHC",
        "BARANGAY HEALTH CENTER OUTSIDE MARILAO": "BHC_OUTSIDE",
        "PRIVATE CLINIC/HOSPITAL IN MARILAO": "PRIVATE_HOSPITAL",
        "PRIVATE CLINIC/HOSPITAL OUTSIDE MARILAO": "PRIVATE_HOSPITAL_OUTSIDE",
    },
    "fp_source": {
        "HEALTH CENTER / RHU": "HEALTH_CENTER",
        "BINIBILI": "PURCHASED",
        "HEALTH CENTER": "HEALTH_CENTER",
    },
    "drink_frequency_per_week": {
        "2-3 BESES": "2_3_WEEK",
        "4-5 BESES": "4_5_WEEK",
    },
    "vitamin_source": {
        "HEALTH CENTER": "HEALTH_CENTER",
        "BINIBILI": "PURCHASED",
    },
    "adult_vaccine_source": {
        "HEALTH CENTER / PAMPUBLIKONG OSPITAL": "PUBLIC",
        "PRIBADONG KLINIKA / OSPITAL": "PRIVATE",
    },
    "exercise_frequency": {
        "2-3 BESES": "2_3_WEEK",
        "4-5 BESES": "4_5_WEEK",
        "ARAW-ARAW": "DAILY",
    },
    "community_problem": {
        "SEGURIDAD": "SECURITY",
        "PANGKABUHAYAN": "LIVELIHOOD",
        "KALUSUGAN": "HEALTH",
        "KALINISAN": "SANITATION",
        "IBA PA": "OTHER",
    },
}

SET_MAP = {
    "hazard_prone": {
        "BAHA": "FLOOD",
        "LANDSLIDE": "LANDSLIDE",
        "LINDOL": "EARTHQUAKE",
        "BAGYO / MALAKAS NA HANGIN": "STORM",
        "COASTAL / TABING-ILOG": "COASTAL",
        "HINDI HAZARD-PRONE": "NONE",
    },
    "gov_aid_details": {
        "PAGKAIN": "FOOD",
        "BIGAS AT MGA DELATA": "RICE_CANNED",
        "PINANSYAL NA AYUDA": "FINANCIAL",
        "IBA PA": "OTHERS",
    },
    "news_sources": {
        "TELEBISYON/RADYO": "TV_RADIO",
        "FACEBOOK/SOCIAL MEDIA": "SOCIAL_MEDIA",
        "BARANGAY OFFICIAL/TANOD": "BARANGAY_OFFICIAL",
        "KAPITBAHAY": "NEIGHBOR",
        "BULLETIN BOARD": "BULLETIN",
    },
    "monthly_pension_types": {
        "WALA": "NONE",
        "NONE": "NONE",
        "SSS": "SSS",
        "GSIS": "GSIS",
        "PVAO": "PVAO",
        "AFPSLAI": "AFPSLAI",
        "DSWD SOCIAL PENSION": "DSWD_SOCIAL_PENSION",
        "LOCAL PENSION": "LOCAL_PENSION",
        "OTHERS": "OTHERS",
        "OTHER": "OTHERS",
    },
}


def _map_water_source(v):
    s = _norm(v)
    if not s:
        return None
    if "MAIN_METER" in s:
        return "MAIN_METER"
    if "SUBMETER" in s:
        return "SUBMETER"
    if s == "POSO/DEEPWELL":
        return "DEEPWELL"
    if "RASYON" in s:
        return "RATION"
    if "ILOG" in s or "SAPA" in s:
        return "RIVER"
    if "IBA" in s:
        return "OTHERS"
    return None


def _map_flood_count(v):
    s = _norm(v)
    if not s:
        return None
    if "WALA" in s or s == "NONE":
        return "NONE"
    if "ISANG" in s or "1" in s:
        return "ONCE"
    if "2" in s:
        return "2"
    if "3" in s:
        return "3"
    if "4" in s:
        return "4"
    if "5" in s:
        return "5_PLUS"
    return None


def _map_flood_height(v):
    s = _norm(v)
    if not s:
        return None
    if "WALA" in s or s == "NONE":
        return "NONE"
    if "1" in s:
        return "1FT"
    if "2" in s:
        return "2FT"
    if "3" in s:
        return "3FT"
    if "4" in s:
        return "4FT"
    if "5" in s:
        return "5FT_PLUS"
    return None


def handle_survey_submit(
    connection,
    data,
    date_created,
    require_linked_family_head=True,
    require_respondent_relationship=True,
    auto_commit=True,
):
    raw = data.get("form_data") or data.get("formData") or ""
    if not raw:
        return json_response({"status": False, "message": "form_data is required"}, 400)
    print(f"Parsed Data: {data}")

    try:
        form = json.loads(raw) if isinstance(raw, str) else raw
        if not isinstance(form, dict):
            return json_response({"status": False, "message": "form_data must be object"}, 400)
    except Exception as e:
        return json_response({"status": False, "message": "Invalid form_data JSON", "error": str(e)}, 400)

    full_name = _sanitize(form.get("full_name")) or " ".join(
        x for x in [_sanitize(form.get("first_name")), _sanitize(form.get("middle_name")), _sanitize(form.get("last_name"))] if x
    )

    respondent_is_household_head = _to_bool(form.get("is_household_head"))
    respondent_is_family_head = _to_bool(form.get("is_family_head"))
    respondent_linked_family_head = _first_non_empty(
        form.get("respondent_linked_family_head"),
        form.get("linked_family_head_name"),
        form.get("family_head_name"),
    )
    respondent_linked_family_head_name = _first_non_empty(
        form.get("linked_family_head_name"),
        form.get("respondent_linked_family_head"),
        form.get("family_head_name"),
    )
    respondent_linked_family_head_id = _first_non_empty(
        form.get("linked_family_head_id"),
        form.get("respondent_linked_family_head_id"),
        form.get("family_head_id"),
        form.get("parent_id"),
    )
    respondent_relationship = _normalize_relationship(
        form.get("respondent_relationship") or form.get("relationship"),
        form.get("respondent_relationship_other"),
    )

    family_step_label = "Step 2"

    if respondent_is_household_head is None:
        return json_response({"status": False, "message": f"{family_step_label} validation failed: household head answer is required."}, 400)
    if respondent_is_family_head is None:
        return json_response({"status": False, "message": f"{family_step_label} validation failed: family head answer is required."}, 400)
    if require_respondent_relationship and not _sanitize(respondent_relationship):
        return json_response({"status": False, "message": f"{family_step_label} validation failed: respondent relationship is required."}, 400)
    if not require_respondent_relationship and not _sanitize(respondent_relationship):
        respondent_relationship = "Family Member"

    family_members_payload = [m for m in _as_list(form.get("family_members")) if isinstance(m, dict)]
    respondent_full_name_for_hierarchy = _build_full_name(form)

    family_head_names = set()
    if respondent_is_family_head == 1 and respondent_full_name_for_hierarchy:
        family_head_names.add(_norm(respondent_full_name_for_hierarchy))

    linked_checks = []
    family_member_household_head_count = 0
    member_payload_ids = set()
    member_parent_links = []
    for idx, member in enumerate(family_members_payload, start=1):
        member_name = _build_full_name(member)
        member_is_family_head = _to_bool(member.get("is_family_head"))
        member_is_household_head = _to_bool(member.get("is_household_head"))
        member_linked_family_head = _first_non_empty(
            member.get("family_head_name"),
            member.get("linked_family_head_name"),
            member.get("linked_family_head"),
        )
        member_payload_id = _first_non_empty(
            member.get("id"),
            member.get("member_id"),
            member.get("uuid"),
            member.get("_id"),
            f"member_{idx}",
        )
        member_payload_id = str(member_payload_id or "").strip()
        if not member_payload_id:
            member_payload_id = f"member_{idx}"

        member_payload_key = _norm(member_payload_id)
        if member_payload_key in member_payload_ids:
            return json_response(
                {
                    "status": False,
                    "message": f"{family_step_label} validation failed: Duplicate family member id '{member_payload_id}'.",
                },
                400,
            )
        member_payload_ids.add(member_payload_key)

        member_parent_id = _first_non_empty(
            member.get("parent_id"),
            member.get("parent_member_id"),
            member.get("parent"),
        )
        if _sanitize(member_parent_id):
            member_parent_links.append((idx, member_payload_key, _norm(str(member_parent_id).strip())))

        if member_is_household_head == 1:
            family_member_household_head_count += 1

        if member_is_family_head == 1:
            if not _sanitize(member_name):
                return json_response(
                    {
                        "status": False,
                        "message": f"{family_step_label} validation failed: Family member #{idx} is marked as Family Head but has no name.",
                    },
                    400,
                )
            family_head_names.add(_norm(member_name))
        elif require_linked_family_head:
            linked_checks.append((idx, member_linked_family_head))

    household_head_count = (1 if respondent_is_household_head == 1 else 0) + family_member_household_head_count
    if household_head_count == 0:
        return json_response(
            {
                "status": False,
                "message": f"{family_step_label} validation failed: set exactly one Household Head (respondent or family member).",
            },
            400,
        )
    if household_head_count > 1:
        return json_response(
            {
                "status": False,
                "message": f"{family_step_label} validation failed: only one Household Head is allowed across respondent and family members.",
            },
            400,
        )

    # Validate parent_id links only when they reference known payload member ids.
    parent_by_member = {}
    for idx, child_key, parent_key in member_parent_links:
        if child_key == parent_key:
            return json_response(
                {
                    "status": False,
                    "message": f"{family_step_label} validation failed: Family member #{idx} cannot be its own parent.",
                },
                400,
            )
        if parent_key in member_payload_ids:
            parent_by_member[child_key] = parent_key

    for node in parent_by_member.keys():
        seen = set()
        cursor = node
        while cursor in parent_by_member:
            if cursor in seen:
                return json_response(
                    {
                        "status": False,
                        "message": f"{family_step_label} validation failed: parent_id cycle detected in family members.",
                    },
                    400,
                )
            seen.add(cursor)
            cursor = parent_by_member[cursor]

    if require_linked_family_head:
        if respondent_is_family_head == 0 and not _sanitize(respondent_linked_family_head):
            return json_response(
                {
                    "status": False,
                    "message": f"{family_step_label} validation failed: select linked family head for respondent.",
                },
                400,
            )

        if respondent_is_household_head == 1 and respondent_is_family_head == 0 and _norm(respondent_linked_family_head) == "MAIN HOUSEHOLD HEAD":
            return json_response(
                {
                    "status": False,
                    "message": f"{family_step_label} validation failed: Household Head cannot link to Main Household Head as family head when Family Head is No.",
                },
                400,
            )

        if respondent_is_family_head == 0 and not family_head_names:
            return json_response(
                {
                    "status": False,
                    "message": f"{family_step_label} validation failed: add at least one Family Head before linking non-family-head members.",
                },
                400,
            )

        allowed_family_head_links = set(family_head_names)
        if respondent_is_household_head == 1:
            allowed_family_head_links.add("MAIN HOUSEHOLD HEAD")

        if respondent_is_family_head == 0 and _sanitize(respondent_linked_family_head):
            if _norm(respondent_linked_family_head) not in allowed_family_head_links:
                return json_response(
                    {
                        "status": False,
                        "message": f"{family_step_label} validation failed: respondent linked family head is not in current family head list.",
                    },
                    400,
                )

        for idx, linked_name in linked_checks:
            if not _sanitize(linked_name):
                return json_response(
                    {
                        "status": False,
                        "message": f"{family_step_label} validation failed: Family member #{idx} must select a linked family head.",
                    },
                    400,
                )
            if _norm(linked_name) not in allowed_family_head_links:
                return json_response(
                    {
                        "status": False,
                        "message": f"{family_step_label} validation failed: Family member #{idx} linked family head is not in current family head list.",
                    },
                    400,
                )

    have_work = _norm(form.get("have_work"))
    employed_flag = _to_bool(form.get("have_work"))
    if employed_flag is None:
        employed_flag = 1 if have_work in ("EMPLOYED", "SELF-EMPLOYED", "SELF EMPLOYED") else 0

    facility_raw = _sanitize(form.get("where_consult")) or _sanitize(form.get("prenatal_checkup_location"))
    facility_code = _map_enum(facility_raw, ENUM_MAP["where_consult"])

    vaccines = []
    for x in _as_list(form.get("adult_vaccine_list")) + _as_list(form.get("vaccine_list")):
        sx = _sanitize(x)
        if sx and sx not in vaccines:
            vaccines.append(sx)
    vaccines_u = [_norm(v) for v in vaccines]
    religion_raw = form.get("religion")
    religion_code = _map_enum(religion_raw, ENUM_MAP["religion"])
    if _sanitize(religion_raw) and not religion_code:
        religion_code = "OTHERS"
    secondary_dependents = _as_unique_names(form.get("secondary_dependents"))
    if not secondary_dependents:
        secondary_dependents = _as_unique_names(form.get("dependents"))
    dependents_joined = ", ".join(secondary_dependents) if secondary_dependents else _sanitize(form.get("dependents"))
    app_device_user_name = _first_non_empty(
        form.get("user_name"),
        form.get("username"),
        data.get("user_name"),
        data.get("username"),
    )
    app_device_id = _first_non_empty(
        form.get("device_id"),
        data.get("device_id"),
    )
    if not app_device_user_name:
        return json_response({"status": False, "message": "user_name is required for app_device_user."}, 400)
    if not app_device_id:
        return json_response({"status": False, "message": "device_id is required for app_device_user."}, 400)

    highest_educ_attain = _normalize_highest_educ_attain(
        _first_non_empty(
            form.get("highest_educ_attain"),
            form.get("school"),
        )
    )
    is_als_elementary = "ALS ELEMENTARY" in _norm(highest_educ_attain)
    als_elementary_school_name = _sanitize(
        _first_non_empty(
            form.get("als_elementary_school_name"),
            form.get("als_elementary_learning_center_name"),
        )
    )
    als_elementary_school_type = _sanitize(
        _first_non_empty(
            form.get("als_elementary_school_type"),
            form.get("als_elementary_program_type"),
        )
    )
    als_elementary_year_graduated = _sanitize(
        _first_non_empty(
            form.get("als_elementary_year_graduated"),
            form.get("als_elementary_year_passed"),
        )
    )
    als_elementary_school_address = _sanitize(
        _first_non_empty(
            form.get("als_elementary_school_address"),
            form.get("als_elementary_test_center_address"),
        )
    )
    if not is_als_elementary:
        als_elementary_school_name = None
        als_elementary_school_type = None
        als_elementary_year_graduated = None
        als_elementary_school_address = None

    is_als_secondary = "ALS SECONDARY" in _norm(highest_educ_attain)
    als_secondary_school_name = _sanitize(
        _first_non_empty(
            form.get("als_secondary_school_name"),
            form.get("als_secondary_learning_center_name"),
        )
    )
    als_secondary_school_type = _sanitize(
        _first_non_empty(
            form.get("als_secondary_school_type"),
            form.get("als_secondary_program_type"),
        )
    )
    als_secondary_year_graduated = _sanitize(
        _first_non_empty(
            form.get("als_secondary_year_graduated"),
            form.get("als_secondary_year_passed"),
        )
    )
    als_secondary_school_address = _sanitize(
        _first_non_empty(
            form.get("als_secondary_school_address"),
            form.get("als_secondary_test_center_address"),
        )
    )
    if not is_als_secondary:
        als_secondary_school_name = None
        als_secondary_school_type = None
        als_secondary_year_graduated = None
        als_secondary_school_address = None

    age_years = _to_int(form.get("age"), None)
    is_age_0_5 = age_years is not None and 0 <= age_years <= 5
    is_studying_age_0_5 = _to_bool(
        _first_non_empty(
            form.get("is_studying_age_0_5"),
            form.get("is_studying_0_5"),
        )
    )
    not_studying_reason_age_0_5 = _sanitize(
        _first_non_empty(
            form.get("not_studying_reason_age_0_5"),
            form.get("not_studying_reason_0_5"),
        )
    )
    if not is_age_0_5:
        is_studying_age_0_5 = None
        not_studying_reason_age_0_5 = None
    elif is_studying_age_0_5 == 1:
        not_studying_reason_age_0_5 = None

    household_row = {
        "household_code": None,
        "family_id": _first_non_empty(form.get("family_id"), data.get("family_id")),
        "full_name": full_name,
        "first_name": form.get("first_name"),
        "middle_name": form.get("middle_name"),
        "last_name": form.get("last_name"),
        "suffix": form.get("suffix"),
        "gender": form.get("gender"),
        "birth_date": _to_yyyy_mm_dd(form.get("birthdate")),
        "age": _to_int(form.get("age"), None),
        "birth_place": form.get("birth_place"),
        "citizenship": form.get("citizenship"),
        "ethnicity": form.get("ethnicity"),
        "civil_status": form.get("civil_status"),
        "religion": religion_code,
        "email": form.get("email_address"),
        "mobile": form.get("mobile_number"),
        "address": form.get("address"),
        "region": form.get("region"),
        "province": form.get("province"),
        "municipality": form.get("municipality"),
        "barangay": form.get("barangay"),
        "house_unit_block_lot_no": form.get("house_unit_block_lot_no"),
        "street_name": form.get("street_name"),
        "subdivision_village": form.get("subdivision_village"),
        "purok_sitio": _first_non_empty(form.get("purok_sitio"), form.get("purok_street")),
        "purok_street": _first_non_empty(form.get("purok_sitio"), form.get("purok_street")),
        "latitude": form.get("latitude"),
        "longitude": form.get("longitude"),
        "valid_gov_id": form.get("valid_government_id"),
        "philsys_id": form.get("philsys_id"),
        "philhealth_no": form.get("philhealth_no"),
        "primary_members": form.get("primary_members"),
        "dependents": dependents_joined,
        "is_registered_voter": _to_bool(form.get("is_registered_voter")),
        "is_studying_age_0_5": is_studying_age_0_5,
        "not_studying_reason_age_0_5": not_studying_reason_age_0_5,
        "is_household_head": _to_bool(form.get("is_household_head")),
        "linked_family_head_name": respondent_linked_family_head_name,
        "linked_family_head_id": respondent_linked_family_head_id,
        "sss_no": form.get("sss"),
        "pagibig_no": form.get("pagibig"),
        "gsis_no": form.get("gsis"),
        "elementary_school_name": form.get("elementary_school_name"),
        "elementary_school_type": form.get("elementary_school_type"),
        "elementary_year_graduated": _first_non_empty(
            form.get("elementary_year_graduated"),
            form.get("elementary_year"),
        ),
        "elementary_school_address": form.get("elementary_school_address"),
        "als_elementary_school_name": als_elementary_school_name,
        "als_elementary_school_type": als_elementary_school_type,
        "als_elementary_year_graduated": als_elementary_year_graduated,
        "als_elementary_school_address": als_elementary_school_address,
        "highschool_school_name": form.get("highschool_school_name"),
        "highschool_school_type": form.get("highschool_school_type"),
        "highschool_year_graduated": _first_non_empty(
            form.get("highschool_year_graduated"),
            form.get("highschool_year"),
        ),
        "highschool_school_address": form.get("highschool_school_address"),
        "als_secondary_school_name": als_secondary_school_name,
        "als_secondary_school_type": als_secondary_school_type,
        "als_secondary_year_graduated": als_secondary_year_graduated,
        "als_secondary_school_address": als_secondary_school_address,
        "college_course": form.get("college_course"),
        "college_school_name": form.get("college_school_name"),
        "college_school_type": form.get("college_school_type"),
        "college_year_graduated": _first_non_empty(
            form.get("college_year_graduated"),
            form.get("college_year"),
        ),
        "college_school_address": form.get("college_school_address"),
        "masteral_school_name": form.get("masteral_school_name"),
        "masteral_school_type": form.get("masteral_school_type"),
        "masteral_year_graduated": _first_non_empty(
            form.get("masteral_year_graduated"),
            form.get("masteral_year"),
        ),
        "masteral_school_address": form.get("masteral_school_address"),
        "doctorate_school_name": form.get("doctorate_school_name"),
        "doctorate_school_type": form.get("doctorate_school_type"),
        "doctorate_year_graduated": _first_non_empty(
            form.get("doctorate_year_graduated"),
            form.get("doctorate_year"),
        ),
        "doctorate_school_address": form.get("doctorate_school_address"),
        "highest_educ_attain": highest_educ_attain,
        "date_created": date_created,
    }

    files_row = {
        "selfie_url": _sanitize(form.get("verify_photo")) or _sanitize(form.get("capture_id")),
        "capture_id_url": form.get("capture_id"),
        "house_picture_url": form.get("capture_house"),
        "signature_url": form.get("signature"),
        "date_created": date_created,
    }

    flood_count = _map_flood_count(form.get("flood_frequency"))
    electricity_source = _map_set(
        form.get("electricity_source"),
        ENUM_MAP["electricity_source"],
    )
    electric_company_meter_type = _map_enum(
        _first_non_empty(
            form.get("electric_company_meter_type"),
            form.get("electricity_company_meter_type"),
            form.get("electric_meter_type"),
        ),
        ENUM_MAP["electric_company_meter_type"],
    )
    electricity_sources = [x.strip() for x in str(electricity_source or "").split(",") if x.strip()]
    if "COMPANY" not in electricity_sources:
        electric_company_meter_type = None

    residence_row = {
        "years_in_city": _map_enum(form.get("years_in_residence"), ENUM_MAP["years_in_residence"]),
        "house_ownership": _map_enum(form.get("housing_tenure"), ENUM_MAP["housing_tenure"]),
        "house_ownership_other": form.get("housing_tenure_other"),
        "house_type": _map_enum(form.get("house_type"), ENUM_MAP["house_type"]),
        "has_toilet": _to_bool(form.get("own_toilet")),
        "toilet_count": _to_int(form.get("count_toilet"), _to_int(form.get("toilet_count"), None)),
        "house_material": _map_enum(form.get("where_house_made"), ENUM_MAP["where_house_made"]),
        "has_electricity": _to_bool(form.get("have_electricity")),
        "electricity_source": electricity_source,
        "electricity_source_other": form.get("electricity_source_other"),
        "electric_company_meter_type": electric_company_meter_type,
        "has_water": _to_bool(form.get("have_water")),
        "water_source": _map_water_source(form.get("water_source")),
        "water_source_other": form.get("water_source_other"),
        "cooking_fuel": _map_enum(form.get("source_cook"), ENUM_MAP["source_cook"]),
        "has_internet": _to_bool(form.get("internet_access")),
        "internet_type": _map_enum(form.get("internet_reason"), ENUM_MAP["internet_reason"]),
        "has_pets": _to_bool(form.get("have_pets")),
        "dog_count": _to_int(form.get("dog_count"), None),
        "dog_vaccinated": _to_bool(form.get("is_dog_vaccinated")),
        "cat_count": _to_int(form.get("cat_count"), None),
        "cat_vaccinated": _to_bool(form.get("is_cat_vaccinated")),
        "other_pets": form.get("other_pets"),
        "garbage_disposal": _map_enum(form.get("waste_method"), ENUM_MAP["waste_method"]),
        "garbage_disposal_other": form.get("waste_other"),
        "garbage_collection_freq": _map_enum(form.get("waste_frequency"), ENUM_MAP["waste_frequency"]),
        "disaster_prone": _map_set(form.get("hazard_prone"), SET_MAP["hazard_prone"]),
        "house_damaged_by_disaster": _to_bool(form.get("house_damaged")),
        "disaster_type": form.get("house_damage_details"),
        "is_received_government_aid": _to_bool(form.get("is_received_government_aid")),
        "received_government_aid": _map_set(form.get("gov_aid_details"), SET_MAP["gov_aid_details"]),
        "government_aid_other": form.get("gov_aid_details_others"),
        "flood_experience_count": flood_count,
        "flood_height": None if flood_count == "NONE" else _map_flood_height(form.get("flood_height")),
        "has_go_bag": _to_bool(form.get("go_bag")),
        "knows_evac_center": _to_bool(form.get("is_know_evac_center")),
        "other_housemates": _map_enum(form.get("co_residence_status"), ENUM_MAP["co_residence_status"]),
        "have_maid": _to_bool(form.get("have_maid")),
        "maid_fullname": form.get("maid_fullname"),
        "maid_dob": _to_yyyy_mm_dd(form.get("maid_dob")),
        "maid_age": form.get("maid_age"),
        "maid_birth_place": form.get("maid_birth_place"),
        "maid_ethnicity": form.get("maid_ethnicity"),
        "maid_how_long_serve_family": form.get("maid_long_serve_date"),
        "maid_have_sss": _to_bool(form.get("maid_have_sss")),
        "date_created": date_created,
    }

    family_row = {
        "is_household_head": _to_bool(form.get("is_household_head")),
        "is_family_head": _to_bool(form.get("is_family_head")),
        "has_spouse": _to_bool(form.get("has_husband_wife")),
        "has_live_in_partner": _to_bool(
            _first_non_empty(
                form.get("has_live_in_partner"),
                form.get("live_in_partner"),
            )
        ),
        "live_in_partner_fullname": _first_non_empty(
            form.get("live_in_partner_fullname"),
            form.get("partner_fullname"),
        ),
        "live_in_partner_gender": _first_non_empty(
            form.get("live_in_partner_gender"),
            form.get("partner_gender"),
        ),
        "live_in_partner_birthdate": _to_yyyy_mm_dd(
            _first_non_empty(
                form.get("live_in_partner_birthdate"),
                form.get("partner_birthdate"),
                form.get("partner_birthday"),
            )
        ),
        "spouse_fullname": form.get("spouse_name"),
        "marital_status": _map_enum(form.get("spouse_status"), ENUM_MAP["spouse_status"]),
        "children_0_3": _to_int(form.get("children_0_3_years_old"), 0),
        "children_4_12": _to_int(form.get("children_4_12_years_old"), 0),
        "children_13_17": _to_int(form.get("children_13_17_years_old"), 0),
        "children_18_above": _to_int(form.get("children_18_up"), 0),
        "has_ofw": _to_bool(form.get("have_ofw")),
        "ofw_count": form.get("ofw_count"),
        "ofw_fullname": form.get("ofw_name"),
        "ofw_relationship": _map_enum(form.get("ofw_relationship"), ENUM_MAP["ofw_relationship_family"]),
        "ofw_country": form.get("ofw_country"),
        "ofw_job": form.get("ofw_job"),
        "ofw_start_date": _to_yyyy_mm_dd(form.get("ofw_since")),
        "date_created": date_created,
    }

    setup = _norm(form.get("skilled_work_setup"))
    nat_comp = None
    for c in _as_list(form.get("national_competencies")):
        nat_comp = _map_enum(c, ENUM_MAP["national_competency"])
        if nat_comp:
            break

    monthly_pension_types = _map_set(
        _first_non_empty(
            form.get("monthly_pension_types"),
            form.get("monthly_pension"),
        ),
        SET_MAP["monthly_pension_types"],
    )
    monthly_pension_types_list = [x.strip() for x in str(monthly_pension_types or "").split(",") if x.strip()]
    monthly_pension_other = _sanitize(
        _first_non_empty(
            form.get("monthly_pension_other"),
            form.get("pension_other"),
        )
    )
    if "NONE" in monthly_pension_types_list:
        monthly_pension_types = "NONE"
        monthly_pension_other = None
    elif "OTHERS" not in monthly_pension_types_list:
        monthly_pension_other = None

    secondary_sector_groups_raw = _as_list(
        _first_non_empty(
            form.get("secondary_sector_groups"),
            form.get("sector_groups"),
        )
    )
    secondary_sector_groups = []
    for item in secondary_sector_groups_raw:
        mapped = _normalize_primary_sector(item)
        if not mapped:
            continue
        if mapped not in secondary_sector_groups:
            secondary_sector_groups.append(mapped)
    if any(_norm(item) in ("WALA", "NONE") for item in secondary_sector_groups):
        secondary_sector_groups = ["WALA"]
    secondary_sector_other = _sanitize(form.get("secondary_sector_other"))
    if any(_norm(item) == "IBA PA" for item in secondary_sector_groups):
        if not secondary_sector_other:
            for raw in secondary_sector_groups_raw:
                raw_text = _sanitize(raw)
                if raw_text and _norm(raw_text) not in ("IBA PA", "OTHER", "OTHERS"):
                    secondary_sector_other = raw_text
                    break
    else:
        secondary_sector_other = None

    primary_sector_input = _first_non_empty(
        form.get("primary_sector"),
        secondary_sector_groups[0] if secondary_sector_groups else None,
    )
    primary_sector = _normalize_primary_sector(primary_sector_input)
    primary_sector_other = _sanitize(form.get("primary_sector_other"))
    if _norm(primary_sector) == "WALA":
        primary_sector_other = None
    elif _norm(primary_sector) == "IBA PA":
        if not primary_sector_other:
            raw_primary_sector = _sanitize(primary_sector_input)
            if raw_primary_sector and _norm(raw_primary_sector) not in ("IBA PA", "OTHER", "OTHERS"):
                primary_sector_other = raw_primary_sector
    else:
        primary_sector_other = None

    employment_row = {
        "employed": employed_flag,
        "employment_status": _map_enum(form.get("work_type"), ENUM_MAP["work_type"]),
        "work_sector": _map_enum(form.get("work_location"), ENUM_MAP["work_location"]),
        "primary_sector": primary_sector,
        "primary_sector_other": primary_sector_other,
        "secondary_sector_groups": ",".join(secondary_sector_groups) if secondary_sector_groups else None,
        "secondary_sector_other": secondary_sector_other,
        "position": form.get("work_position"),
        "employer": form.get("employer_name"),
        "employer_address": form.get("employer_address"),
        "monthly_income_range": _map_enum(form.get("monthly_income_range"), ENUM_MAP["monthly_income_range"]),
        "financial_support_from_relatives_friends": _to_bool(
            _first_non_empty(
                form.get("financial_support_from_relatives_friends"),
                form.get("is_financial_support_from_relatives_friends"),
                form.get("financial_support_from_relatives"),
                form.get("receive_financial_support"),
            )
        ),
        "monthly_pension_types": monthly_pension_types,
        "monthly_pension_other": monthly_pension_other,
        "skilled_worker_type": _map_enum(form.get("skilled_worker_type"), ENUM_MAP["skilled_worker_type"]) or ("OTHER" if _sanitize(form.get("skilled_worker_type")) else None),
        "skilled_worker_other": form.get("skilled_worker_type_other"),
        "is_use_additional_income": _to_bool(
            _first_non_empty(
                form.get("is_use_additional_income"),
                form.get("use_additional_income"),
            )
        ),
        "is_oncall_freelance": 1 if ("ON-CALL" in setup or "FREELANCE" in setup) else (0 if setup else None),
        "is_employed": 1 if setup == "EMPLOYED" else (0 if setup else None),
        "company_address": form.get("skilled_work_company_address"),
        "monthly_income": _to_decimal(form.get("skilled_monthly_income")),
        "has_csc_eligibility": _to_bool(form.get("csc_eligibility")),
        "national_competency": nat_comp,
        "national_competency_other": form.get("national_competency_other"),
        "certification_date_issued": _to_yyyy_mm_dd(form.get("tesda_date_issued")),
        "certification_valid_until": _to_yyyy_mm_dd(form.get("tesda_valid_until")),
        "assessment_date": _to_yyyy_mm_dd(form.get("tesda_assessment_date")),
        "assessment_place": form.get("tesda_assessment_place"),
        "training_school": form.get("tesda_training_school"),
        "training_date": _to_yyyy_mm_dd(form.get("tesda_training_date")),
        "trainer_name": form.get("tesda_trainer_name"),
        "monthly_expense_ranking": form.get("monthly_expense_ranking") if isinstance(form.get("monthly_expense_ranking"), str) else json.dumps(form.get("monthly_expense_ranking") or {}),
        "financial_problem_type": form.get("financial_problem_type"),
        "financial_problem_other": form.get("financial_problem_other"),
        "is_have_business": _to_bool(form.get("have_own_income_business")),
        "business_kind": _sanitize(form.get("business_type")) or _sanitize(form.get("business_type_others")),
        "business_count": _to_int(
            _first_non_empty(
                form.get("business_count"),
                form.get("no_of_business"),
                form.get("number_of_business"),
            ),
            None,
        ),
        "date_created": date_created,
    }

    nutrition_row = {
        "food_source": _map_set(form.get("source_food"), ENUM_MAP["source_food"]),
        "food_source_other": form.get("source_food_other"),
        "served_vegetables": _map_enum(form.get("food_gulay"), ENUM_MAP["served_frequency"]),
        "served_fish": _map_enum(form.get("food_isda"), ENUM_MAP["served_frequency"]),
        "served_meat": _map_enum(form.get("food_karne"), ENUM_MAP["served_frequency"]),
        "served_fruits": _map_enum(form.get("food_prutas"), ENUM_MAP["served_frequency"]),
        "served_noodles_canned": _map_enum(form.get("food_noodles_de_lata"), ENUM_MAP["served_frequency"]),
        "drinking_water_source": _map_enum(form.get("source_water"), ENUM_MAP["source_water_drinking"]),
        "drinking_water_source_other": form.get("source_water_other"),
        "uses_iodized_salt": _to_bool(form.get("use_iodized_salt")),
        "uses_fortified_foods": _to_bool(form.get("eat_fortified_food")),
        "has_vegetable_garden": _to_bool(form.get("plant_vegetables")),
        "has_poultry": _to_bool(form.get("raise_poultry")),
        "poultry_details": _sanitize(form.get("poultry_details")) or _sanitize(form.get("poultry_details_other")),
        "has_fishpond": 1 if _to_int(form.get("poultry_palaisdaan_count"), 0) > 0 else 0,
        "fishpond_size": form.get("poultry_palaisdaan_count"),
        "date_created": date_created,
    }

    fp_methods = [str(x) for x in _as_list(form.get("family_planning_methods")) if _sanitize(x)]
    fp_methods_u = [_norm(x) for x in fp_methods]
    fp_source_raw = _sanitize(form.get("family_planning_condoms_source")) or _sanitize(form.get("family_planning_pills_source"))
    legacy_fp_injectables_implant_source = _sanitize(
        _first_non_empty(
            form.get("family_planning_injectables_implant_source"),
            form.get("fp_injectables_implant_source"),
        )
    )
    fp_injectables_source = _sanitize(
        _first_non_empty(
            form.get("family_planning_injectables_source"),
            form.get("fp_injectables_source"),
        )
    )
    fp_implant_source = _sanitize(
        _first_non_empty(
            form.get("family_planning_implant_source"),
            form.get("fp_implant_source"),
        )
    )
    fp_tubal_ligation_source = _sanitize(
        _first_non_empty(
            form.get("family_planning_tubal_ligation_source"),
            form.get("fp_tubal_ligation_source"),
        )
    )
    fp_vasectomy_source = _sanitize(
        _first_non_empty(
            form.get("family_planning_vasectomy_source"),
            form.get("fp_vasectomy_source"),
        )
    )
    if not fp_injectables_source and any("INJECTABLE" in m for m in fp_methods_u):
        fp_injectables_source = legacy_fp_injectables_implant_source
    if not fp_implant_source and any("IMPLANT" in m for m in fp_methods_u):
        fp_implant_source = legacy_fp_injectables_implant_source

    checkup_address = None
    for key in (
        "prenatal_checkup_bhc_marilao_address",
        "prenatal_checkup_bhc_outside_marilao_address",
        "prenatal_checkup_private_marilao_address",
        "prenatal_checkup_private_outside_marilao_address",
        "where_consult_other",
    ):
        if _sanitize(form.get(key)):
            checkup_address = form.get(key)
            break

    alcohol_freq = _map_enum(form.get("drink_frequency_per_week"), ENUM_MAP["drink_frequency_per_week"])
    alcohol_other = None
    if alcohol_freq is None and _sanitize(form.get("drink_frequency_per_week")):
        alcohol_freq = "OTHER"
        alcohol_other = form.get("drink_frequency_per_week")

    health_row = {
        "doctor_consult_freq": _map_enum(form.get("how_often_consult"), ENUM_MAP["how_often_consult"]),
        "first_choice_facility": facility_code,
        "first_choice_other": form.get("where_consult_other") if facility_code == "OTHER" else None,
        "checkup_address": checkup_address,
        "pregnant": _to_bool(form.get("is_pregnant")),
        "regular_menstruation": _to_bool(form.get("has_regular_period")),
        "menarche_age": _to_int(form.get("age_menstruation"), None),
        "menstruation_days": _to_int(form.get("days_menstruation"), None),
        "dysmenorrhea": _to_bool(form.get("pain_during_period")),
        "times_pregnant": _to_int(form.get("times_pregnant"), None),
        "times_gave_birth": _to_int(form.get("times_nanganak"), None),
        "times_miscarried": _to_int(form.get("times_miscarriage"), None),
        "uses_family_planning": _to_bool(form.get("family_planning_method_use")),
        "fp_method": ", ".join(fp_methods) if fp_methods else form.get("family_planning_other"),
        "fp_source": _map_enum(fp_source_raw, ENUM_MAP["fp_source"]),
        "fp_injectables_source": fp_injectables_source,
        "fp_implant_source": fp_implant_source,
        "fp_tubal_ligation_source": fp_tubal_ligation_source,
        "fp_vasectomy_source": fp_vasectomy_source,
        "breastfeeding_now": _to_bool(form.get("breastfeeding")),
        "exclusive_breastfeeding_0_6m": _to_bool(form.get("exclusive_breastfeeding")),
        "formula_milk": _to_bool(form.get("formula_milk")),
        "smoker": _to_bool(form.get("do_you_smoke")),
        "cigarettes_per_day": _to_int(form.get("smoke_sticks_per_day"), None),
        "drinks_alcohol": _to_bool(form.get("do_you_drink")),
        "alcohol_freq": alcohol_freq,
        "alcohol_freq_other": alcohol_other,
        "has_disability": _to_bool(form.get("have_disability")),
        "disability_type": ", ".join(str(x) for x in _as_list(form.get("disability_types")) if _sanitize(x)) or form.get("disability_other"),
        "has_chronic_illness": _to_bool(form.get("have_long_illness")),
        "maintenance_medicines": ", ".join(str((m or {}).get("medicine_name")) for m in _as_list(form.get("maintenance_medicines")) if isinstance(m, dict) and _sanitize((m or {}).get("medicine_name"))),
        "medicines_frequency": ", ".join(str((m or {}).get("how_often_use")) for m in _as_list(form.get("maintenance_medicines")) if isinstance(m, dict) and _sanitize((m or {}).get("how_often_use"))),
        "takes_vitamins_or_herbal": _to_bool(form.get("take_vitamins")),
        "vitamins_or_herbal_details": form.get("vitamin_name"),
        "vitamins_or_herbal_source": _map_enum(form.get("vitamin_source"), ENUM_MAP["vitamin_source"]),
        "has_pneumococcal_vax": 1 if any("PNEUMO" in s for s in vaccines_u) else 0,
        "has_flu_vax": 1 if any("FLU" in s for s in vaccines_u) else 0,
        "has_covid_vax": 1 if any("COVID" in s for s in vaccines_u) else 0,
        "other_vax": ", ".join(v for v, u in zip(vaccines, vaccines_u) if ("PNEUMO" not in u and "FLU" not in u and "COVID" not in u)) or form.get("adult_vaccine_other"),
        "vax_source": _map_enum(form.get("adult_vaccine_source"), ENUM_MAP["adult_vaccine_source"]),
        "exercises": _to_bool(form.get("do_you_exercise")),
        "exercise_freq": _map_enum(form.get("exercise_frequency"), ENUM_MAP["exercise_frequency"]),
        "poor_hearing": _to_bool(form.get("hard_hearing")),
        "blurry_vision": _to_bool(form.get("blurry_eye")),
        "dentist_consult": _to_bool(form.get("do_you_consult_dentist")),
        "has_dentures": _to_bool(form.get("have_dentures")),
        "has_damaged_teeth": _to_bool(form.get("have_broken_teeth")),
        "damaged_teeth_count": _to_int(form.get("broken_teeth_count"), None),
        "tooth_pain": _to_bool(form.get("experience_pain_teeth")),
        "date_created": date_created,
    }

    comm_list = _as_list(form.get("community_problems"))
    main_problem = None
    for c in comm_list:
        main_problem = _map_enum(c, ENUM_MAP["community_problem"])
        if main_problem:
            break

    community_row = {
        "info_source": _map_set(form.get("news_sources"), SET_MAP["news_sources"]),
        "main_problem": main_problem,
        "main_problem_other": form.get("community_problems_other"),
        "satisfied_in_barangay": _to_bool(form.get("satisfied_living_barangay")),
        "unsatisfied_reason": form.get("satisfied_living_reason"),
        "service_sufficient": _to_bool(form.get("satisfied_barangay_service")),
        "insufficient_reason": form.get("satisfied_service_reason"),
        "witnessed_conflict": _to_bool(form.get("conflict_witness")),
        "conflict_details": form.get("conflict_details"),
        "received_complaint": _to_bool(form.get("received_complaint")),
        "received_complaint_details": form.get("received_complaint_details"),
        "filed_complaint_against_other": _to_bool(form.get("filed_complaint")),
        "filed_complaint_details": form.get("filed_complaint_details"),
        "complaint_against_you": _to_bool(form.get("barangay_complaint")),
        "complaint_against_you_details": form.get("barangay_complaint_details"),
        "criminal_record": _to_bool(form.get("criminal_record")),
        "criminal_details": form.get("criminal_record_details"),
        "date_created": date_created,
    }

    try:
        member_ids = []
        with connection.cursor() as cursor:
            provided_code = _sanitize(form.get("household_code"))
            if provided_code and not _household_code_exists(cursor, provided_code):
                household_row["household_code"] = provided_code
            else:
                household_row["household_code"] = _generate_household_code(cursor, form)

            household_id = None
            for _ in range(5):
                try:
                    household_id = _insert_dynamic(cursor, "households", household_row)
                    break
                except pymysql.err.IntegrityError as ie:
                    if "household_code" in str(ie).lower():
                        household_row["household_code"] = _generate_household_code(cursor, form)
                        continue
                    raise
            if household_id is None:
                raise RuntimeError("Failed to generate unique household_code")
            if secondary_dependents and _table_exists(cursor, "household_secondary_dependents"):
                _insert_many(cursor, "household_secondary_dependents", [{
                    "household_id": household_id,
                    "dependent_name": name,
                    "date_created": date_created,
                } for name in secondary_dependents])
            if not _table_exists(cursor, "app_device_user"):
                raise RuntimeError("app_device_user table is required but does not exist.")
            app_device_cols = _table_columns(cursor, "app_device_user")
            required_app_device_cols = {"household_id", "user_name", "device_id"}
            missing_app_device_cols = [c for c in required_app_device_cols if c not in app_device_cols]
            if missing_app_device_cols:
                raise RuntimeError(
                    f"app_device_user is missing required columns: {', '.join(sorted(missing_app_device_cols))}"
                )
            _replace_1to1(cursor, "app_device_user", "household_id", household_id, {
                "user_name": app_device_user_name,
                "device_id": app_device_id,
                "date_created": date_created,
            })
            _replace_1to1(cursor, "household_files", "household_id", household_id, files_row)
            _replace_1to1(cursor, "household_residence", "household_id", household_id, residence_row)
            _replace_1to1(cursor, "household_family", "household_id", household_id, family_row)
            _replace_1to1(cursor, "household_employment", "household_id", household_id, employment_row)
            _replace_1to1(cursor, "household_nutrition", "household_id", household_id, nutrition_row)
            _replace_1to1(cursor, "household_health", "household_id", household_id, health_row)
            _replace_1to1(cursor, "household_community", "household_id", household_id, community_row)

            respondent_family_head_name = respondent_linked_family_head
            if respondent_is_family_head == 1 or not require_linked_family_head:
                respondent_family_head_name = None

            respondent_full_name = respondent_full_name_for_hierarchy
            respondent_gender = _first_non_empty(form.get("gender"), form.get("sex"))
            respondent_birth_date = _to_yyyy_mm_dd(_first_non_empty(form.get("birthdate"), form.get("birth_date")))
            respondent_age = _to_int(form.get("age"), None)

            if respondent_full_name:
                respondent_member_id = _insert_dynamic(cursor, "household_members", {
                    "household_id": household_id,
                    "full_name": respondent_full_name,
                    "first_name": form.get("first_name"),
                    "middle_name": form.get("middle_name"),
                    "last_name": form.get("last_name"),
                    "suffix": form.get("suffix"),
                    "relationship": respondent_relationship,
                    "relationship_with_hh": respondent_relationship,
                    "is_household_head": respondent_is_household_head,
                    "is_family_head": respondent_is_family_head,
                    "family_head_name": respondent_family_head_name,
                    "linked_family_head_name": respondent_family_head_name,
                    "payload_member_id": "respondent_main",
                    "payload_parent_id": None,
                    "gender": respondent_gender,
                    "birth_date": respondent_birth_date,
                    "age": respondent_age,
                    "date_created": date_created,
                })
                member_ids.append(respondent_member_id)

                respondent_pic = _first_non_empty(
                    form.get("capture_id"),
                    form.get("verify_photo"),
                    form.get("picture_url"),
                )
                if respondent_pic:
                    _upsert_member_row(cursor, "member_files", respondent_member_id, {
                        "picture_url": respondent_pic,
                        "date_created": date_created,
                    })

            for m in family_members_payload:
                if not isinstance(m, dict):
                    continue
                relationship = _first_non_empty(
                    m.get("relationship"),
                    m.get("relation"),
                    m.get("temp_relation"),
                    m.get("other_relation"),
                )
                if relationship and _norm(relationship) in ("IBA PA", "IBA", "OTHER", "OTHERS"):
                    relationship = _first_non_empty(m.get("other_relation"), relationship)

                member_gender = _first_non_empty(m.get("gender"), m.get("sex"))
                member_birth_date = _to_yyyy_mm_dd(_first_non_empty(m.get("birth_date"), m.get("birthdate")))
                member_birth_order = _to_int(_first_non_empty(m.get("birth_order"), m.get("order_no")), None)
                member_has_pwd = _to_bool(_first_non_empty(m.get("has_pwd"), m.get("have_pwd_id")))
                member_pwd_id = _first_non_empty(m.get("pwd_id"), m.get("pwd_id_number"), m.get("member_pwd_id"))
                member_is_household_head = _to_bool(m.get("is_household_head"))
                member_is_family_head = _to_bool(m.get("is_family_head"))
                member_family_head_name = _first_non_empty(
                    m.get("family_head_name"),
                    m.get("linked_family_head_name"),
                    m.get("linked_family_head"),
                )
                if not require_linked_family_head:
                    member_family_head_name = None
                member_relationship_with_hh = _normalize_relationship(
                    _first_non_empty(
                        m.get("relationship_with_hh"),
                        m.get("relationship"),
                        m.get("relation"),
                    ),
                    m.get("other_relation"),
                )
                member_payload_id = _first_non_empty(
                    m.get("id"),
                    m.get("member_id"),
                    m.get("uuid"),
                    m.get("_id"),
                )
                member_parent_id = _first_non_empty(
                    m.get("parent_id"),
                    m.get("parent_member_id"),
                    m.get("parent"),
                )
                if member_is_family_head == 1:
                    member_family_head_name = None

                mid = _insert_dynamic(cursor, "household_members", {
                    "household_id": household_id,
                    "full_name": m.get("full_name") or m.get("name"),
                    "first_name": m.get("first_name"),
                    "middle_name": m.get("middle_name"),
                    "last_name": m.get("last_name"),
                    "suffix": m.get("suffix"),
                    "relationship": relationship,
                    "relationship_with_hh": member_relationship_with_hh,
                    "is_household_head": member_is_household_head,
                    "is_family_head": member_is_family_head,
                    "family_head_name": member_family_head_name,
                    "linked_family_head_name": member_family_head_name,
                    "payload_member_id": member_payload_id,
                    "payload_parent_id": member_parent_id,
                    "gender": member_gender,
                    "birth_date": member_birth_date,
                    "age": _to_int(m.get("age"), None),
                    "birth_order": member_birth_order,
                    "has_pwd": member_has_pwd,
                    "pwd_id": member_pwd_id,
                    "date_created": date_created,
                })
                member_ids.append(mid)
                pic = _first_non_empty(m.get("picture_url"), m.get("photo_url"), m.get("selfie_url"))
                selfie_path = m.get("selfie_path")
                if not pic and isinstance(selfie_path, str):
                    s = selfie_path.strip().lower()
                    if s.startswith("http://") or s.startswith("https://"):
                        pic = selfie_path.strip()
                if pic:
                    _upsert_member_row(cursor, "member_files", mid, {
                        "picture_url": pic,
                        "date_created": date_created,
                    })

                # Keep member vaccine details when the table exists.
                bcg_date = _to_yyyy_mm_dd(_first_non_empty(m.get("bcg"), m.get("bcg_date")))
                ipv_date = _to_yyyy_mm_dd(_first_non_empty(m.get("ipv"), m.get("ipv_date")))
                hepa_b_date = _to_yyyy_mm_dd(_first_non_empty(m.get("hepa_b"), m.get("hepa_b_date")))
                pcv_date = _to_yyyy_mm_dd(_first_non_empty(m.get("pcv"), m.get("pcv_date")))
                penta_date = _to_yyyy_mm_dd(_first_non_empty(m.get("penta"), m.get("penta_date")))
                mmr_date = _to_yyyy_mm_dd(_first_non_empty(m.get("mmr"), m.get("mmr_date")))
                oral_polio_date = _to_yyyy_mm_dd(_first_non_empty(m.get("oral_polio"), m.get("oral_polio_date")))
                covid19_date = _to_yyyy_mm_dd(_first_non_empty(m.get("covid19"), m.get("covid19_date")))
                vaccine_site = _first_non_empty(m.get("where_vaccine"), m.get("vaccine_site"))

                legacy_vaccine_name = _first_non_empty(m.get("vaccine_name"))
                legacy_vaccine_date = _to_yyyy_mm_dd(m.get("vaccine_date"))
                if not legacy_vaccine_name:
                    vaccine_pairs = [
                        ("BCG", bcg_date),
                        ("IPV", ipv_date),
                        ("HEPA_B", hepa_b_date),
                        ("PCV", pcv_date),
                        ("PENTA", penta_date),
                        ("MMR", mmr_date),
                        ("ORAL_POLIO", oral_polio_date),
                        ("COVID19", covid19_date),
                    ]
                    for vname, vdate in vaccine_pairs:
                        if vdate:
                            legacy_vaccine_name = vname
                            legacy_vaccine_date = vdate
                            break

                _upsert_member_row(cursor, "member_vaccines", mid, {
                    "date_created": date_created,
                    "bcg": bcg_date,
                    "ipv": ipv_date,
                    "hepa_b": hepa_b_date,
                    "pcv": pcv_date,
                    "penta": penta_date,
                    "mmr": mmr_date,
                    "oral_polio": oral_polio_date,
                    "covid19": covid19_date,
                    "where_vaccine": vaccine_site,
                    "vaccine_bhc_marilao_address": m.get("vaccine_bhc_marilao_address"),
                    "vaccine_bhc_outside_marilao_address": m.get("vaccine_bhc_outside_marilao_address"),
                    "vaccine_private_marilao_address": m.get("vaccine_private_marilao_address"),
                    "vaccine_private_outside_marilao_address": m.get("vaccine_private_outside_marilao_address"),
                    # alternate column names
                    "bcg_date": bcg_date,
                    "ipv_date": ipv_date,
                    "hepa_b_date": hepa_b_date,
                    "pcv_date": pcv_date,
                    "penta_date": penta_date,
                    "mmr_date": mmr_date,
                    "oral_polio_date": oral_polio_date,
                    "covid19_date": covid19_date,
                    "vaccine_site": vaccine_site,
                    # legacy schema fallback columns
                    "vaccine_name": legacy_vaccine_name,
                    "vaccine_date": legacy_vaccine_date,
                })

                disability_value = m.get("disability")
                if isinstance(disability_value, (list, tuple, set)):
                    disability_value = ", ".join(str(x) for x in disability_value if _sanitize(x))

                # Keep member health details when the table exists.
                _upsert_member_row(cursor, "member_health", mid, {
                    "date_created": date_created,
                    "drink_milk": _to_bool(_first_non_empty(m.get("drink_milk"), m.get("breastfed"))),
                    "drink_milk_others": _first_non_empty(m.get("drink_milk_others"), m.get("milk_type_if_not_breastfed")),
                    "where_from_vitamins": _first_non_empty(m.get("where_from_vitamins"), m.get("vitamin_source")),
                    "eat_vitamins": _to_bool(_first_non_empty(m.get("eat_vitamins"), m.get("vitamins"))),
                    "eat_vitamins_others": _first_non_empty(m.get("eat_vitamins_others"), m.get("vitamin_type")),
                    "born_with_illness": _to_bool(_first_non_empty(m.get("born_with_illness"), m.get("congenital_illness"))),
                    "born_with_illness_details": _first_non_empty(m.get("born_with_illness_details"), m.get("illness_details")),
                    "disability": _first_non_empty(disability_value, m.get("disability_details")),
                    "have_pwd_id": _to_bool(_first_non_empty(m.get("have_pwd_id"), m.get("has_pwd"), m.get("is_pwd"), m.get("physical_disability"))),
                    "if_schooling": _to_bool(_first_non_empty(m.get("if_schooling"), m.get("is_enrolled"), m.get("enrolled"))),
                    "if_schooling_others": m.get("if_schooling_others"),
                    "consult_doctor": _to_bool(m.get("consult_doctor")),
                    "date_consult_doctor": _to_yyyy_mm_dd(_first_non_empty(m.get("date_consult_doctor"), m.get("last_consultation_date"))),
                    "where_consult": _first_non_empty(m.get("where_consult"), m.get("consultation_place")),
                    "is_enrolled": _to_bool(_first_non_empty(m.get("is_enrolled"), m.get("if_schooling"), m.get("enrolled"))),
                    "where_enrolled": _first_non_empty(m.get("where_enrolled"), m.get("school_name")),
                    "have_menstruation": _to_bool(_first_non_empty(m.get("have_menstruation"), m.get("had_menarche"))),
                    "date_menstruation": _to_yyyy_mm_dd(_first_non_empty(m.get("date_menstruation"), m.get("menarche_start_date"))),
                    "is_pregnant": _to_bool(m.get("is_pregnant")),
                    "pregnancy_due_date": _to_yyyy_mm_dd(m.get("pregnancy_due_date")),
                    "multiple_pregnancy": _to_bool(m.get("multiple_pregnancy")),
                    "where_pregnancy_checkup": m.get("where_pregnancy_checkup"),
                    "pregnancy_bhc_marilao_address": m.get("pregnancy_bhc_marilao_address"),
                    "pregnancy_bhc_outside_marilao_address": m.get("pregnancy_bhc_outside_marilao_address"),
                    "pregnancy_private_marilao_address": m.get("pregnancy_private_marilao_address"),
                    "pregnancy_private_outside_marilao_address": m.get("pregnancy_private_outside_marilao_address"),
                    "circumcised": _to_bool(m.get("circumcised")),
                    # alternate column names
                    "has_disability": _to_bool(_first_non_empty(m.get("have_pwd_id"), m.get("has_disability"), m.get("is_pwd"), m.get("physical_disability"))),
                    "disability_type": disability_value,
                    "is_pwd": _to_bool(_first_non_empty(m.get("have_pwd_id"), m.get("is_pwd"), m.get("has_disability"), m.get("physical_disability"))),
                    # legacy schema aliases
                    "breastfed": _to_bool(_first_non_empty(m.get("drink_milk"), m.get("breastfed"))),
                    "milk_type_if_not_breastfed": _first_non_empty(m.get("drink_milk_others"), m.get("milk_type_if_not_breastfed")),
                    "vitamins": _to_bool(_first_non_empty(m.get("eat_vitamins"), m.get("vitamins"))),
                    "vitamin_type": _first_non_empty(m.get("eat_vitamins_others"), m.get("vitamin_type")),
                    "congenital_illness": _to_bool(_first_non_empty(m.get("born_with_illness"), m.get("congenital_illness"))),
                    "illness_details": _first_non_empty(m.get("born_with_illness_details"), m.get("illness_details")),
                    "physical_disability": _to_bool(_first_non_empty(m.get("have_pwd_id"), m.get("has_disability"), m.get("is_pwd"), m.get("physical_disability"))),
                    "disability_details": _first_non_empty(disability_value, m.get("disability_details")),
                    "last_consultation_date": _to_yyyy_mm_dd(_first_non_empty(m.get("date_consult_doctor"), m.get("last_consultation_date"))),
                    "had_menarche": _to_bool(_first_non_empty(m.get("have_menstruation"), m.get("had_menarche"))),
                    "menarche_start_date": _to_yyyy_mm_dd(_first_non_empty(m.get("date_menstruation"), m.get("menarche_start_date"))),
                })

                # Keep member education/civil/voter details when the table exists.
                _upsert_member_row(cursor, "member_education", mid, {
                    "date_created": date_created,
                    "have_regis_birth_cert": _to_bool(_first_non_empty(m.get("have_regis_birth_cert"), m.get("has_birth_cert"))),
                    "go_to_school": _to_bool(_first_non_empty(m.get("go_to_school"), m.get("enrolled"))),
                    "reason_not_go_to_school": _first_non_empty(m.get("reason_not_go_to_school"), m.get("not_enrolled_reason")),
                    "is_scholar": _to_bool(_first_non_empty(m.get("is_scholar"), m.get("scholar"))),
                    "if_have_scholar": _to_bool(_first_non_empty(m.get("if_have_scholar"), m.get("is_scholar"), m.get("scholar"))),
                    "name_scholar_program": _first_non_empty(m.get("name_scholar_program"), m.get("scholarship_program")),
                    "day_care_year": m.get("day_care_year"),
                    "day_care_scholarship": m.get("day_care_scholarship"),
                    "day_care_school": _first_non_empty(m.get("day_care_school"), m.get("school_name")),
                    "elementary_year": m.get("elementary_year"),
                    "elementary_scholarship": m.get("elementary_scholarship"),
                    "elementary_school": m.get("elementary_school"),
                    "senior_high_year": m.get("senior_high_year"),
                    "senior_high_scholarship": m.get("senior_high_scholarship"),
                    "senior_high_school": m.get("senior_high_school"),
                    "college_year": m.get("college_year"),
                    "college_scholarship": m.get("college_scholarship"),
                    "college_school": m.get("college_school"),
                    "course": m.get("course"),
                    "als_marilao_year": m.get("als_marilao_year"),
                    "als_marilao_school": m.get("als_marilao_school"),
                    "als_outside_marilao_year": m.get("als_outside_marilao_year"),
                    "als_outside_marilao_school": m.get("als_outside_marilao_school"),
                    "educational_attainment": m.get("educational_attainment"),
                    "registered_sk": _to_bool(m.get("registered_sk")),
                    "vote_last_election": _to_bool(m.get("vote_last_election")),
                    "registered_comelec": _to_bool(m.get("registered_comelec")),
                    "occupation": _first_non_empty(m.get("occupation"), m.get("job"), m.get("work")),
                    "civil_status": _first_non_empty(m.get("civil_status"), m.get("marital_status")),
                    # legacy schema aliases
                    "enrolled": _to_bool(_first_non_empty(m.get("go_to_school"), m.get("enrolled"))),
                    "not_enrolled_reason": _first_non_empty(m.get("reason_not_go_to_school"), m.get("not_enrolled_reason")),
                    "scholar": _to_bool(_first_non_empty(m.get("if_have_scholar"), m.get("is_scholar"), m.get("scholar"))),
                    "school_name": _first_non_empty(
                        m.get("day_care_school"),
                        m.get("elementary_school"),
                        m.get("senior_high_school"),
                        m.get("college_school"),
                        m.get("als_marilao_school"),
                        m.get("als_outside_marilao_school"),
                        m.get("school_name"),
                    ),
                    "year_level": _first_non_empty(
                        m.get("day_care_year"),
                        m.get("elementary_year"),
                        m.get("senior_high_year"),
                        m.get("college_year"),
                        m.get("als_marilao_year"),
                        m.get("als_outside_marilao_year"),
                        m.get("year_level"),
                    ),
                    "scholarship_program": _first_non_empty(m.get("name_scholar_program"), m.get("scholarship_program")),
                })

            aid_values = _as_list(form.get("government_aid_type"))
            if not aid_values:
                aid_values = _as_list(form.get("government_aid_types"))

            aid_other = _sanitize(form.get("government_aid_type_other"))
            aid_rows = []
            seen_aid = set()
            for aid in aid_values:
                aid_name = _sanitize(aid)
                if not aid_name:
                    continue

                aid_norm = _norm(aid_name)
                if aid_norm == "WALA" or aid_norm in seen_aid:
                    continue

                seen_aid.add(aid_norm)
                aid_rows.append(
                    {
                        "household_id": household_id,
                        "aid_name": aid_name,
                        "aid_other": aid_other if aid_norm in ("IBA PA", "OTHER", "OTHERS") else None,
                        "date_created": date_created,
                    }
                )

            if aid_rows:
                _insert_many(cursor, "household_aid", aid_rows)

            if _sanitize(form.get("financial_problem_type")):
                _insert_many(cursor, "household_financial_problems", [{
                    "household_id": household_id,
                    "problem_name": form.get("financial_problem_type"),
                    "problem_other": form.get("financial_problem_other"),
                    "date_created": date_created,
                }])

            sectors = []
            for name, reg, sid in [
                ("SENIOR_CITIZEN", form.get("senior_citizen_registered"), form.get("senior_citizen_id_number")),
                ("SOLO_PARENT", form.get("solo_parent_registered"), form.get("solo_parent_id_number")),
                ("PWD", form.get("pwd_registered"), form.get("pwd_id_number")),
                ("OFW", form.get("ofw_sector_registered"), form.get("ofw_sector_id_number")),
                ("FISHERFOLK", form.get("fisherfolk_registered"), form.get("fisherfolk_id_number")),
                ("FARMER", form.get("farmer_registered"), form.get("farmer_id_number")),
                ("TODA", form.get("toda_registered"), form.get("toda_id_number")),
            ]:
                if reg is None and not _sanitize(sid):
                    continue
                sectors.append({"household_id": household_id, "sector_name": name, "registered": _to_bool(reg), "id_number": sid, "date_created": date_created})

            sector_groups_payload = list(secondary_sector_groups)
            if not sector_groups_payload and _sanitize(primary_sector):
                sector_groups_payload = [primary_sector]

            for g in sector_groups_payload:
                sg = _sanitize(g)
                if not sg:
                    continue

                sg_norm = _norm(sg)
                if sg_norm in ("WALA", "NONE"):
                    continue
                if sg_norm in ("IBA PA", "OTHER", "OTHERS"):
                    sg = _sanitize(secondary_sector_other) or sg

                if all(_norm(x["sector_name"]) != _norm(sg) for x in sectors):
                    sectors.append({"household_id": household_id, "sector_name": sg, "registered": 1, "id_number": None, "date_created": date_created})

            if _table_exists(cursor, "household_sectors"):
                for s in sectors:
                    try:
                        cursor.execute(
                            """
                            INSERT INTO household_sectors (household_id, sector_name, registered, id_number, date_created)
                            VALUES (%s,%s,%s,%s,%s)
                            ON DUPLICATE KEY UPDATE registered=VALUES(registered), id_number=VALUES(id_number)
                            """,
                            (s["household_id"], s["sector_name"], s["registered"], s["id_number"], s["date_created"]),
                        )
                    except Exception:
                        pass

            asset_rows = []
            count_keys = {
                "CAR / JEEP / VAN": "asset_car_jeep_van_count",
                "TRICYCLE / MOTORCYCLE / E-BIKE": "asset_tricycle_motorcycle_ebike_count",
                "BICYCLE": "asset_bicycle_count",
                "PEDICAB": "asset_pedicab_count",
                "TELEVISION": "asset_television_count",
                "COMPONENTS / STEREO / KARAOKE / VIDEOKE": "asset_components_stereo_karaoke_videoke_count",
                "CELLPHONE / TABLET": "asset_cellphone_tablet_count",
            }
            for a in _as_list(form.get("assets_selected")):
                name = _sanitize(a)
                if not name:
                    continue
                k = count_keys.get(_norm(name))
                qty = _to_int(form.get(k), None) if k else None
                asset_rows.append({
                    "household_id": household_id,
                    "asset_name": name,
                    "quantity": qty,
                    "extra_info": form.get("asset_other") if _norm(name) == "IBA PA" else None,
                    "date_created": date_created,
                })

            for label, value in [
                ("LAND_AGRICULTURAL_SQM", form.get("asset_land_agricultural_sqm")),
                ("LAND_RESIDENTIAL_SQM", form.get("asset_land_residential_sqm")),
                ("LAND_COMMERCIAL_SQM", form.get("asset_land_commercial_sqm")),
            ]:
                if _sanitize(value):
                    asset_rows.append({"household_id": household_id, "asset_name": label, "quantity": None, "extra_info": str(value), "date_created": date_created})

            _insert_many(cursor, "household_assets", asset_rows)

            cond_rows = []
            for c in _as_list(form.get("chronic_illness_types")):
                if _sanitize(c):
                    cond_rows.append({"household_id": household_id, "condition_name": c, "condition_other": None, "date_created": date_created})
            if _sanitize(form.get("chronic_illness_other_details")):
                cond_rows.append({"household_id": household_id, "condition_name": "OTHER", "condition_other": form.get("chronic_illness_other_details"), "date_created": date_created})
            _insert_many(cursor, "household_conditions", cond_rows)

            med_rows = []
            for m in _as_list(form.get("maintenance_medicines")):
                if isinstance(m, dict) and _sanitize(m.get("medicine_name")):
                    med_rows.append({"household_id": household_id, "medicine_name": m.get("medicine_name"), "how_often_use": m.get("how_often_use"), "date_created": date_created})
            _insert_many(cursor, "household_main_meds", med_rows)

            if _to_bool(form.get("have_ofw")) == 1 or _sanitize(form.get("ofw_name")):
                _insert_many(cursor, "household_ofw", [{
                    "household_id": household_id,
                    "ofw_name": form.get("ofw_name"),
                    "relationship": _map_enum(form.get("ofw_relationship"), ENUM_MAP["ofw_relationship_table"]) or "OTHER",
                    "relationship_other": None,
                    "country": form.get("ofw_country"),
                    "job": form.get("ofw_job"),
                    "since_date": _to_yyyy_mm_dd(form.get("ofw_since")),
                    "date_created": date_created,
                }])

            if _table_exists(cursor, "household_privacy_consents"):
                _insert_many(cursor, "household_privacy_consents", [{
                    "household_id": household_id,
                    "consented": _to_bool(form.get("privacy_policy_consent")),
                    "consented_at": _to_yyyy_mm_dd_hh_mm_ss(form.get("privacy_policy_consent_at")),
                    "date_created": date_created,
                }])

            if _table_exists(cursor, "household_submit_payloads"):
                _insert_many(cursor, "household_submit_payloads", [{
                    "household_id": household_id,
                    "payload_json": json.dumps(form, ensure_ascii=False),
                    "date_created": date_created,
                }])

        if auto_commit:
            connection.commit()
        return json_response(
            {
                "status": True,
                "message": "Survey saved",
                "data": {
                    "household_id": household_id,
                    "household_code": household_row.get("household_code"),
                    "family_id": household_row.get("family_id"),
                    "member_ids": member_ids,
                },
            },
            200,
        )

    except Exception as e:
        try:
            connection.rollback()
        except Exception:
            pass
        logger.exception("survey.db_error: %s", e)
        return json_response({"status": False, "message": "DB error", "error": str(e)}, 500)


def handle_survey_submit_no_linked_family_head(connection, data, date_created, auto_commit=True):
    return handle_survey_submit(
        connection,
        data,
        date_created,
        require_linked_family_head=False,
        require_respondent_relationship=False,
        auto_commit=auto_commit,
    )


def handle_submit_profiling_list(connection, data, date_created):
    raw = data.get("form_data_list") or data.get("formDataList") or ""
    if not raw:
        return json_response({"status": False, "message": "form_data_list is required"}, 400)

    try:
        form_data_list = json.loads(raw) if isinstance(raw, str) else raw
    except Exception as e:
        return json_response({"status": False, "message": "Invalid form_data_list JSON", "error": str(e)}, 400)

    if not isinstance(form_data_list, list):
        return json_response({"status": False, "message": "form_data_list must be array"}, 400)
    if not form_data_list:
        return json_response({"status": False, "message": "form_data_list must not be empty"}, 400)

    submitted = []
    shared_family_id = _sanitize(data.get("family_id"))
    for idx, item in enumerate(form_data_list, start=1):
        if not isinstance(item, dict):
            try:
                connection.rollback()
            except Exception:
                pass
            return json_response(
                {"status": False, "message": f"Item {idx} must be object"},
                400,
            )

        item_form = item.get("form_data", item)
        if isinstance(item_form, str):
            try:
                item_form = json.loads(item_form)
            except Exception as e:
                try:
                    connection.rollback()
                except Exception:
                    pass
                return json_response(
                    {"status": False, "message": f"Item {idx} has invalid form_data JSON", "error": str(e)},
                    400,
                )

        if not isinstance(item_form, dict):
            try:
                connection.rollback()
            except Exception:
                pass
            return json_response(
                {"status": False, "message": f"Item {idx} form_data must be object"},
                400,
            )

        if not shared_family_id:
            shared_family_id = _first_non_empty(item_form.get("family_id"), item.get("family_id"))
        if not shared_family_id:
            shared_family_id = _generate_family_id()

        item_data = dict(data or {})
        item_data["family_id"] = shared_family_id
        item_data["form_data"] = _prepare_submit_profiling_list_item(
            item_form,
            shared_family_id=shared_family_id,
        )

        item_response = handle_survey_submit_no_linked_family_head(
            connection,
            item_data,
            date_created,
            auto_commit=False,
        )
        status_code = int(item_response.get("statusCode") or 500)
        body_raw = item_response.get("body")

        try:
            body = json.loads(body_raw) if isinstance(body_raw, str) else (body_raw or {})
        except Exception:
            body = {}

        item_ok = 200 <= status_code < 300 and bool(body.get("status"))
        if not item_ok:
            try:
                connection.rollback()
            except Exception:
                pass
            return json_response(
                {
                    "status": False,
                    "message": f"submit_profiling_list failed at item {idx}",
                    "failed_index": idx - 1,
                    "submitted_count": 0,
                    "error": body.get("message") or "Unknown error",
                    "data": [],
                },
                status_code if status_code >= 400 else 500,
            )

        submitted.append(
            {
                "index": idx - 1,
                "message": body.get("message"),
                "data": body.get("data"),
            }
        )

    connection.commit()
    return json_response(
        {
            "status": True,
            "message": "Profiling list saved",
            "family_id": shared_family_id,
            "submitted_count": len(submitted),
            "data": submitted,
        },
        200,
    )


def handle_refuse_survey_submit(connection, data, date_created):
    raw = data.get("form_data") or data.get("formData") or ""
    if not raw:
        return json_response({"status": False, "message": "form_data is required"}, 400)

    try:
        form = json.loads(raw) if isinstance(raw, str) else raw
        if not isinstance(form, dict):
            return json_response({"status": False, "message": "form_data must be object"}, 400)
    except Exception as e:
        return json_response({"status": False, "message": "Invalid form_data JSON", "error": str(e)}, 400)

    created_at = _to_yyyy_mm_dd_hh_mm_ss(
        _first_non_empty(
            form.get("date_created"),
            form.get("created_at"),
            data.get("date_created"),
            data.get("created_at"),
        )
    ) or date_created
    app_refuse_device_user_name = _first_non_empty(
        form.get("user_name"),
        form.get("username"),
        data.get("user_name"),
        data.get("username"),
    )
    app_refuse_device_id = _first_non_empty(
        form.get("device_id"),
        data.get("device_id"),
    )
    app_refuse_device_name = _first_non_empty(
        form.get("device_name"),
        data.get("device_name"),
    )
    if not app_refuse_device_user_name:
        return json_response(
            {
                "status": False,
                "message": "user_name is required for app_refuse_device_user.",
            },
            400,
        )
    if not app_refuse_device_id:
        return json_response(
            {
                "status": False,
                "message": "device_id is required for app_refuse_device_user.",
            },
            400,
        )
    if not app_refuse_device_name:
        return json_response(
            {
                "status": False,
                "message": "device_name is required for app_refuse_device_user.",
            },
            400,
        )

    row = {
        "latitude": _to_decimal(form.get("latitude")),
        "longitude": _to_decimal(form.get("longitude")),
        "capture_house": form.get("capture_house"),
        "remarks": _first_non_empty(form.get("remarks"), data.get("remarks")),
        "region": _first_non_empty(form.get("region"), data.get("region")),
        "province": _first_non_empty(form.get("province"), data.get("province")),
        "municipality": _first_non_empty(
            form.get("municipality"),
            form.get("city"),
            data.get("municipality"),
            data.get("city"),
        ),
        "barangay": _first_non_empty(form.get("barangay"), data.get("barangay")),
        "house_unit_block_lot_no": form.get("house_unit_block_lot_no"),
        "street_name": form.get("street_name"),
        "subdivision_village": form.get("subdivision_village"),
        "purok_sitio": form.get("purok_sitio"),
        "date_created": created_at,
    }

    try:
        with connection.cursor() as cursor:
            if not _table_exists(cursor, "refuse_survey"):
                return json_response({"status": False, "message": "Missing table: refuse_survey"}, 500)
            if not _table_exists(cursor, "app_refuse_device_user"):
                return json_response(
                    {
                        "status": False,
                        "message": "Missing table: app_refuse_device_user",
                    },
                    500,
                )

            app_refuse_device_cols = _table_columns(cursor, "app_refuse_device_user")
            required_app_refuse_device_cols = {"refuse_id", "user_name", "device_id", "device_name"}
            missing_app_refuse_device_cols = [
                c for c in required_app_refuse_device_cols if c not in app_refuse_device_cols
            ]
            if missing_app_refuse_device_cols:
                raise RuntimeError(
                    f"app_refuse_device_user is missing required columns: {', '.join(sorted(missing_app_refuse_device_cols))}"
                )

            refuse_id = _insert_dynamic(cursor, "refuse_survey", row)
            _replace_1to1(
                cursor,
                "app_refuse_device_user",
                "refuse_id",
                refuse_id,
                {
                    "user_name": app_refuse_device_user_name,
                    "device_id": app_refuse_device_id,
                    "device_name": app_refuse_device_name,
                    "date_created": created_at,
                },
            )

        connection.commit()
        return json_response(
            {
                "status": True,
                "message": "Refuse survey saved",
                "data": {
                    "refuse_survey_id": refuse_id,
                },
            },
            200,
        )
    except Exception as e:
        try:
            connection.rollback()
        except Exception:
            pass
        logger.exception("refuse_survey.db_error: %s", e)
        return json_response({"status": False, "message": "DB error", "error": str(e)}, 500)


def lambda_handler(event, context):
    connection = None
    try:
        if (event.get("httpMethod") or "").upper() == "OPTIONS":
            return json_response({"ok": True}, 200)

        now = datetime.utcnow() + timedelta(hours=8)
        date_created = now.strftime("%Y-%m-%d %H:%M:%S")

        data, parse_err = _parse_fields(event)
        if parse_err:
            return parse_err

        endpoint = (data.get("endpoint") or "").strip()
        db_name = (data.get("db_name") or "").strip()
        token = (data.get("token") or "").strip()

        if not token:
            return json_response({"status": False, "message": "Missing token"}, 400)
        if not db_name:
            return json_response({"status": False, "message": "Missing db_name"}, 400)
        if endpoint and endpoint not in ("survey_submit", "submit_profiling_list", "refuse_survey_submit"):
            return json_response({"status": False, "message": f"Unknown endpoint: {endpoint}"}, 400)

        connection = check_token(token, db_name)
        if not connection:
            return json_response({"status": False, "message": "Access Denied"}, 403)

        if endpoint == "submit_profiling_list":
            return handle_submit_profiling_list(connection, data, date_created)
        if endpoint == "refuse_survey_submit":
            return handle_refuse_survey_submit(connection, data, date_created)

        return handle_survey_submit(connection, data, date_created)

    except Exception as e:
        logger.exception("unhandled: %s", e)
        return json_response({"status": False, "message": "Internal error", "error": str(e)}, 500)

    finally:
        try:
            if connection:
                connection.close()
        except Exception:
            pass
