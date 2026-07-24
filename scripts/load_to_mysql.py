import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

# EDIT these three values to match your MySQL setup
USER = "root"
PASSWORD = "mysql@SUKH9"   # special characters like @ are handled safely by URL.create() below
HOST = "localhost"
DB = "pharma_analytics"

# URL.create() safely encodes special characters (@, :, /, etc.) in the password.
# An f-string like f"mysql+pymysql://{USER}:{PASSWORD}@{HOST}/{DB}" breaks when the
# password itself contains an @ - which is exactly what caused your error.
url = URL.create(
    drivername="mysql+pymysql",
    username=USER,
    password=PASSWORD,
    host=HOST,
    database=DB,
)
engine = create_engine(url)

prescribers = pd.read_csv("data/prescribers.csv")
prescribers.to_sql("prescribers", engine, if_exists="append", index=False)

prescriptions = pd.read_csv("data/prescriptions.csv")[
    ["prescription_id","prescriber_id","drug_name","drug_category",
     "month","year","units_prescribed","total_cost"]
]
prescriptions.to_sql("prescriptions", engine, if_exists="append", index=False)

print("Loaded:", len(prescribers), "prescribers,", len(prescriptions), "prescriptions")