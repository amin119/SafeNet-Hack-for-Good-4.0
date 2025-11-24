# Back/scripts/add_user_columns.py
from dotenv import load_dotenv
import os
import pymysql
from urllib.parse import urlparse

load_dotenv()
DATABASE_URL = os.getenv("DATABASE_URL")  # ou la variable que vous utilisez

if not DATABASE_URL:
    print("DATABASE_URL not set in .env")
    raise SystemExit(1)

# parse mysql://user:pass@host:port/dbname
parsed = urlparse(DATABASE_URL)
user = parsed.username
password = parsed.password
host = parsed.hostname or "localhost"
port = parsed.port or 3306
db = parsed.path.lstrip('/')

conn = pymysql.connect(host=host, user=user, password=password, database=db, port=port, autocommit=True)
stmts = [
"ALTER TABLE `user` ADD COLUMN `car_make` VARCHAR(255) NULL;",
"ALTER TABLE `user` ADD COLUMN `car_model` VARCHAR(255) NULL;",
"ALTER TABLE `user` ADD COLUMN `car_year` INT NULL;",
"ALTER TABLE `user` ADD COLUMN `license_plate` VARCHAR(255) NULL;",
"ALTER TABLE `user` ADD COLUMN `car_color` VARCHAR(255) NULL;",
"ALTER TABLE `user` ADD COLUMN `share_anonymous_location` TINYINT(1) DEFAULT 0;",
"ALTER TABLE `user` ADD COLUMN `share_anonymous_crash` TINYINT(1) DEFAULT 0;",
"ALTER TABLE `user` ADD COLUMN `full_name` VARCHAR(255) NULL;",
"ALTER TABLE `user` ADD COLUMN `birth_date` DATE NULL;",
"ALTER TABLE `user` ADD COLUMN `emergency_contact_name` VARCHAR(255) NULL;",
"ALTER TABLE `user` ADD COLUMN `emergency_number` VARCHAR(50) NULL;",
"ALTER TABLE `user` ADD COLUMN `medical_diabetes` TINYINT(1) DEFAULT 0;",
"ALTER TABLE `user` ADD COLUMN `medical_severe_allergies` TINYINT(1) DEFAULT 0;",
"ALTER TABLE `user` ADD COLUMN `medical_epilepsy` TINYINT(1) DEFAULT 0;",
"ALTER TABLE `user` ADD COLUMN `medical_other` TEXT NULL;",
"ALTER TABLE `user` ADD COLUMN `avatar_path` TEXT NULL;"
]

with conn.cursor() as cur:
    for s in stmts:
        try:
            print("Executing:", s)
            cur.execute(s)
        except Exception as e:
            print("Skipped/failed:", e)
print("Done.")