import os
import smtplib
from email.message import EmailMessage
import logging

LOG = logging.getLogger("back.email")


def send_password_reset_email(to_email: str, reset_link: str):
    """Send a simple password reset email using SMTP. Config via env vars:
    SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, FROM_EMAIL.
    This is a best-effort function; failures are logged but do not raise.
    """
    host = os.getenv("SMTP_HOST")
    port = int(os.getenv("SMTP_PORT", "587"))
    user = os.getenv("SMTP_USER")
    password = os.getenv("SMTP_PASS")
    from_addr = os.getenv("FROM_EMAIL", "noreply@example.com")

    msg = EmailMessage()
    msg["Subject"] = "Password reset"
    msg["From"] = from_addr
    msg["To"] = to_email
    msg.set_content(f"Click the link to reset your password: {reset_link}")

    if not host or not user or not password:
        LOG.warning("SMTP config missing; skipping sending email to %s", to_email)
        return False

    try:
        with smtplib.SMTP(host, port, timeout=10) as s:
            s.starttls()
            s.login(user, password)
            s.send_message(msg)
        LOG.info("Sent password reset to %s", to_email)
        return True
    except Exception:
        LOG.exception("Failed to send password reset email to %s", to_email)
        return False
