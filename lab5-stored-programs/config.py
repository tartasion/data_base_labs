"""MySQL connection settings (read from environment variables)."""
import os


class Config:
    DB_HOST = os.getenv("DB_HOST", "127.0.0.1")
    DB_PORT = int(os.getenv("DB_PORT", "3306"))
    DB_USER = os.getenv("DB_USER", "student")
    DB_PASSWORD = os.getenv("DB_PASSWORD", "NewPass123")
    DB_NAME = os.getenv("DB_NAME", "feedback_db")
