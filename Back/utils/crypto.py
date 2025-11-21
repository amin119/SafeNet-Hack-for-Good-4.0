import os
import base64
import logging

try:
    from cryptography.fernet import Fernet
    _HAS_CRYPTO = True
except Exception:
    Fernet = None  # type: ignore
    _HAS_CRYPTO = False

LOG = logging.getLogger("back.crypto")


def _get_key() -> bytes:
    key = os.getenv("FERNET_KEY")
    if key:
        return key.encode()
    if _HAS_CRYPTO:
        # generate a local ephemeral key (not for production)
        k = Fernet.generate_key()
        LOG.warning("FERNET_KEY not set; generated ephemeral key for encryption (not persisted). Set FERNET_KEY in env for persistence.)")
        return k
    LOG.warning("cryptography not installed; falling back to plaintext storage for license_plate")
    return b""


def encrypt_text(plaintext: str) -> str:
    """Encrypt text using Fernet if available. Returns base64 str (or raw plaintext if crypto missing)."""
    key = _get_key()
    if not key or not _HAS_CRYPTO:
        return plaintext
    f = Fernet(key)
    token = f.encrypt(plaintext.encode())
    return base64.urlsafe_b64encode(token).decode()


def decrypt_text(token_b64: str) -> str:
    """Decrypt previously encrypted text. If cryptography missing, returns input."""
    key = _get_key()
    if not key or not _HAS_CRYPTO:
        return token_b64
    try:
        token = base64.urlsafe_b64decode(token_b64.encode())
        f = Fernet(key)
        plain = f.decrypt(token)
        return plain.decode()
    except Exception:
        LOG.exception("Failed to decrypt token")
        return token_b64
