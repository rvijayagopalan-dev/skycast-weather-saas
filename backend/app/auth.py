from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt import PyJWKClient, InvalidTokenError
from .config import settings
bearer = HTTPBearer()
_jwks = PyJWKClient(f"{settings.supabase_url}/auth/v1/.well-known/jwks.json")
def current_user(credentials: HTTPAuthorizationCredentials = Depends(bearer)):
    import jwt
    try:
        key = _jwks.get_signing_key_from_jwt(credentials.credentials)
        return jwt.decode(credentials.credentials, key.key, algorithms=["ES256", "RS256"], audience=settings.supabase_jwt_audience, options={"require":["exp","sub"]})
    except Exception as exc:
        raise HTTPException(status_code=401, detail="Invalid or expired access token") from exc
