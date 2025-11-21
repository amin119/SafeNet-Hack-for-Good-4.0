import os
from typing import Generator
from sqlmodel import create_engine, SQLModel, Session
from dotenv import load_dotenv

# Load .env if present for local development
load_dotenv()

# Prefer DATABASE_URL env var (e.g. MySQL or Postgres). If present, use it; otherwise fall back to local sqlite for convenience.
DATABASE_URL = os.getenv("DATABASE_URL")
if DATABASE_URL:
    # SQLModel / SQLAlchemy will accept a MySQL URL such as:
    #   mysql+pymysql://user:password@host:3306/dbname
    # or a Postgres URL such as:
    #   postgresql+psycopg2://user:password@host:5432/dbname
    engine = create_engine(DATABASE_URL, echo=False, pool_pre_ping=True)
else:
    DB_FILE = "sqlite:///./fastapi_prototype.db"
    # allow connections from multiple threads (TestClient runs app in worker threads)
    engine = create_engine(DB_FILE, echo=False, connect_args={"check_same_thread": False})


def get_session() -> Generator[Session, None, None]:
    """FastAPI dependency that yields a SQLModel Session."""
    with Session(engine) as session:
        yield session
