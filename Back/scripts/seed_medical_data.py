import sys
import os
from datetime import datetime

# Add parent directory to path to import from Back
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from sqlmodel import Session, select
from db import engine
from models import User
from auth import get_password_hash

def seed_medical_data():
    with Session(engine) as session:
        # Check for users
        users = session.exec(select(User)).all()
        
        if not users:
            print("No users found. Creating a test user...")
            user = User(
                email="test@example.com",
                full_name="Test User",
                hashed_password=get_password_hash("password123"),
                is_admin=True,
                created_at=datetime.utcnow()
            )
            session.add(user)
            users = [user]
        
        print(f"Found {len(users)} users. Updating medical data...")
        
        # Update first user with full medical profile
        u1 = users[0]
        u1.emergency_contact_name = "Jane Doe"
        u1.emergency_number = "+1-555-0101"
        u1.birth_date = datetime(1990, 5, 15)
        u1.medical_diabetes = True
        u1.medical_severe_allergies = True
        u1.medical_other = "Penicillin allergy"
        session.add(u1)
        print(f"Updated {u1.email} with Diabetes/Allergy info.")
        
        # Update second user if exists
        if len(users) > 1:
            u2 = users[1]
            u2.emergency_contact_name = "Bob Smith"
            u2.emergency_number = "+1-555-0102"
            u2.birth_date = datetime(1985, 8, 20)
            u2.medical_epilepsy = True
            session.add(u2)
            print(f"Updated {u2.email} with Epilepsy info.")
            
        session.commit()
        print("Medical data seeding complete.")

if __name__ == "__main__":
    seed_medical_data()
