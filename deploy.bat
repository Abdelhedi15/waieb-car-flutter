@echo off
echo ============================================
echo   WAIEB CAR - Deploiement des fichiers fixes
echo ============================================
echo.

SET PROJECT=C:\Users\Lenovo\Desktop\carpfe\waieb_car
SET SRC=%~dp0

echo Copie des fichiers corriges...
echo.

copy /Y "%SRC%admin_dashboard_screen.dart"    "%PROJECT%\lib\screens\admin\admin_dashboard_screen.dart"
echo [OK] admin_dashboard_screen.dart

copy /Y "%SRC%users_management_screen.dart"   "%PROJECT%\lib\screens\admin\users_management_screen.dart"
echo [OK] users_management_screen.dart

copy /Y "%SRC%contracts_screen.dart"          "%PROJECT%\lib\screens\admin\contracts_screen.dart"
echo [OK] contracts_screen.dart

copy /Y "%SRC%vehicles_management_screen.dart" "%PROJECT%\lib\screens\admin\vehicles_management_screen.dart"
echo [OK] vehicles_management_screen.dart

copy /Y "%SRC%home_screen.dart"               "%PROJECT%\lib\screens\home_screen.dart"
echo [OK] home_screen.dart

copy /Y "%SRC%reservation_screen.dart"        "%PROJECT%\lib\screens\reservation_screen.dart"
echo [OK] reservation_screen.dart

copy /Y "%SRC%wallet_screen.dart"             "%PROJECT%\lib\screens\wallet_screen.dart"
echo [OK] wallet_screen.dart

copy /Y "%SRC%register_screen.dart"           "%PROJECT%\lib\screens\auth\register_screen.dart"
echo [OK] register_screen.dart

copy /Y "%SRC%chat_support_screen.dart"       "%PROJECT%\lib\screens\chat_support_screen.dart"
echo [OK] chat_support_screen.dart

copy /Y "%SRC%staff_dashboard_screen.dart"    "%PROJECT%\lib\screens\employee\staff_dashboard_screen.dart"
echo [OK] staff_dashboard_screen.dart

copy /Y "%SRC%profile_screen.dart"            "%PROJECT%\lib\screens\profile\profile_screen.dart"
echo [OK] profile_screen.dart

copy /Y "%SRC%my_reservations_screen.dart"    "%PROJECT%\lib\screens\reservations\my_reservations_screen.dart"
echo [OK] my_reservations_screen.dart

copy /Y "%SRC%payment_screen.dart"            "%PROJECT%\lib\screens\reservations\payment_screen.dart"
echo [OK] payment_screen.dart

copy /Y "%SRC%settings_screen.dart"           "%PROJECT%\lib\screens\settings\settings_screen.dart"
echo [OK] settings_screen.dart

copy /Y "%SRC%export_service.dart"            "%PROJECT%\lib\services\export_service.dart"
echo [OK] export_service.dart

echo.
echo ============================================
echo   Tous les fichiers ont ete deployes !
echo   Lance : flutter analyze
echo ============================================
echo.
pause
