# Madu_Clean

Citizen and Vendor Flutter demo app for the CleanMadurai platform.

## Current Integration

- Demo role selection only: Citizen or Vendor.
- Demo Citizen profiles: Akash, Vijayarajshmi, Dhanushri.
- Demo Vendor profiles: Green Compost Solutions, Madurai Pig Farms, EcoRecycle Tamil Nadu.
- No login, registration, OTP, or password validation.
- Agent calls go to `C:/Madu_AI` FastAPI/LangGraph through `MADU_AI_BASE_URL`.
- Backend data access remains PHP/MySQL through `PHP_API_BASE_URL`.
- Supabase is not used by the active app path.

## Run

```powershell
flutter pub get
flutter run `
  --dart-define=MADU_AI_BASE_URL=http://10.0.2.2:8000 `
  --dart-define=PHP_API_BASE_URL=http://10.0.2.2/clean-madurai-php/api
```

Start XAMPP Apache/MySQL and `C:/Madu_AI` before using Madu AI panels.
