# Taskbar Thermals Fix 1.2.0

[English](README.md) · [Pobierz](https://github.com/artllex/taskbar-thermals-fix/releases/latest) · [Zgłoś problem](https://github.com/artllex/taskbar-thermals-fix/issues)

Niezależna wersja [Taskbar Thermals autorstwa Quenchh](https://github.com/Quenchh/taskbar-thermals) dla Windows 11 x64. **Działa bez Windhawk, bez ładowania modułu do Explorera i bez prywatnych funkcji zmiany warstw okien.**

## Instalacja

Zainstaluj [.NET 8 Desktop Runtime x64](https://dotnet.microsoft.com/download/dotnet/8.0). Wybierz jeden z pakietów w Releases.

- **Aktualizacja** — uruchom `TaskbarThermalsFix-1.2.0-Setup.exe` i wskaż istniejący plik TaskbarThermals.exe. Instalator rozpoznaje oficjalną wersję 1.1.0 wymagającą .NET oraz znane kompilacje local.7 i local.8. Odrzuca nieznane pliki. Zachowuje lokalizację programu i dotychczasowe zadanie autostartu. Robi kopię aplikacji i wyłącza tylko poprzedni moduł zainstalowany przez Taskbar Thermals Fix. Windhawk pozostaje zainstalowany. Osobną kopię modułu dodaną ręcznie wyłącz samodzielnie.
- **Nowa instalacja** — rozpakuj `TaskbarThermals-1.2.0-win-x64.zip` do stałego folderu i uruchom TaskbarThermals.exe. Autostart włączysz prawym przyciskiem myszy na panelu. ZIP nie zastępuje działającej aplikacji ani nie wyłącza starego modułu.

Do odczytu temperatury CPU potrzebne są [PawnIO](https://pawnio.eu) i uprawnienia administratora. Sumy plików zawiera SHA256SUMS.txt. Aby cofnąć aktualizację, odinstaluj **Taskbar Thermals Fix** w ustawieniach Windows. Kopia oryginału jest w `%ProgramData%\TaskbarThermalsFix`. Deinstalator zachowuje później podmieniony plik aplikacji.

## Działanie i ograniczenia

Panel korzysta z przezroczystego okna potomnego głównego paska zadań. Jeśli Windows odrzuci osadzenie, aplikacja wraca do poprzedniego okna, które Start może zasłonić. Struktura paska nie jest oficjalnym interfejsem rozszerzeń i może się zmienić po aktualizacji Windows. Dalszych testów wymagają różne skale DPI, kilka monitorów i restart Explorera.

Narzędzie wycinania jest wyłączone z wykrywania gier pełnoekranowych. [Odczyt GPU](docs/gpu-monitoring.md) wymaga aktywności karty. Przy braku aktywności lub liczników Windows wartości i alerty GPU mogą być niedostępne.

## Budowanie i testy

Windows x64, .NET SDK 8.0.426, PowerShell 7 i Inno Setup 6. Uruchom kolejno `./scripts/build.ps1`, `./tests/installer.tests.ps1` i `./tests/package.tests.ps1`. Wyniki znajdziesz w dist. Otwórz Start, sprawdź odświeżanie panelu, zamknij Start i sprawdź Win+Shift+S oraz Escape.

[MIT](LICENSE) · [Licencja oryginału](vendor/TaskbarThermals/LICENSE) · [Zależności](THIRD-PARTY-NOTICES.md)
