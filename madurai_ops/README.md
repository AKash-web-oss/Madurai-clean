# Madurai_Ops

Worker and Administrator Flutter demo app for CleanMadurai operations.

## Current Integration

- Demo role selection only: Worker or Administrator.
- Demo Worker profiles: Worker 101, Worker 102, Worker 103.
- Demo Administrator profiles: City Admin, Ward Supervisor.
- No login, registration, OTP, or password validation.
- Ops AI calls go to `C:/Madu_AI` FastAPI/LangGraph through `MADU_AI_BASE_URL`.
- Backend data access remains PHP/MySQL through `PHP_API_BASE_URL`.
- Supabase is not used by the active app path.

## Run

```powershell
flutter pub get
flutter run `
  --dart-define=MADU_AI_BASE_URL=http://10.0.2.2:8000 `
  --dart-define=PHP_API_BASE_URL=http://10.0.2.2/clean-madurai-php/api
```

Start XAMPP Apache/MySQL and `C:/Madu_AI` before using Ops AI panels.
