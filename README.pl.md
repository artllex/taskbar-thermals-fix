# Taskbar Thermals Fix

[English](README.md) · [Pobierz](https://github.com/artllex/taskbar-thermals-fix/releases/latest) · [Zgłoś problem](https://github.com/artllex/taskbar-thermals-fix/issues)

Widoczny panel temperatur w Windows 11 i możliwość uśpienia nieużywanej karty graficznej. Wersja **1.1.0** zawiera poprawkę oszczędzania energii GPU oraz dotychczasowe poprawki menu Start i zrzutów ekranu.

To niezależne rozszerzenie [Taskbar Thermals autorstwa Quenchh](https://github.com/Quenchh/taskbar-thermals). Nie jest oficjalnym wydaniem Quenchh ani Windhawk.

## Pobieranie i instalacja

1. Zainstaluj **Taskbar Thermals** i standardową, nieprzenośną wersję **Windhawk x64**.
2. Pobierz `TaskbarThermalsFix-1.1.0-Setup.exe` z [Releases](https://github.com/artllex/taskbar-thermals-fix/releases/latest).
3. Wybierz **Zalecana: oszczędzanie energii GPU i wszystkie poprawki paska** i wskaż obecny `TaskbarThermals.exe`. Aktualizacja może pamiętać wcześniejszy wybór składników; wybierz opcję zalecaną, aby uwzględnić poprawkę GPU.
4. Instalator wykona kopię programu i uruchomi go ponownie. Zachowa preferencje wyświetlania, historię, logi, autostart i pozostałe mody Windhawk.

Aktualizacja aplikacji obsługuje oficjalny plik **Taskbar Thermals 1.1.0 wymagający .NET**, udokumentowane kompilacje `1.1.0-local.7` i poprawioną `1.1.0-local.8`. Nieznane pliki i wersje standalone są odrzucane. Dla nieobsługiwanej aplikacji wybierz **Tylko zgodność z menu Start**, aby zainstalować sam moduł Windhawk.

Program wymaga **.NET 8 Desktop Runtime x64**. Alternatywny `TaskbarThermals-1.1.0-local.8-win-x64.zip` zawiera poprawioną aplikację i licencje; nie dodaje autostartu ani modułu Windhawk.

## Zmiany

| Sytuacja | Działanie |
| --- | --- |
| NVIDIA jest bezczynna lub uśpiona | Program nie otwiera ani nie odpytuje jej czujników; nie pokazuje starej temperatury |
| Karta zaczyna pracować | Liczniki Windows wykrywają aktywność i odczyty temperatury wracają |
| Karta kończy pracę | Proces czujników kończy działanie, karta może zasnąć, a monitoring CPU działa dalej |
| Natywny odczyt GPU ulega awarii przy zmianie urządzeń | Osobny proces chroni główny panel CPU przed zamknięciem |
| Start lub narzędzie zrzutów zasłania panel | Dotychczasowe poprawki Windhawk i aplikacji utrzymują widoczność |

Sprawdzanie aktywności korzysta z pasywnego stanu zasilania urządzenia i liczników właściwego adaptera w Windows, zamiast odpytywać czujniki NVIDIA w celu wykrycia uśpienia. Działa na baterii i zasilaczu. Szczegóły: [monitorowanie GPU i weryfikacja](docs/gpu-monitoring.md).

Moduł Windhawk używa prywatnych interfejsów warstw okien Windows, dlatego zgodność z przyszłymi kompilacjami wymaga sprawdzania. Podstawa: [badania ADeltaX](https://blog.adeltax.com/window-z-order-in-windows-10/).

## Autostart i odinstalowanie

Dotychczasowy autostart Taskbar Thermals uruchamia ten sam plik po zalogowaniu. Dla poprawki warstw okien pozostaw także włączony autostart Windhawk. Instalator nie tworzy drugiego wpisu ani nie zmienia wyzwalacza logowania.

Odinstalowanie: **Ustawienia Windows → Aplikacje → Zainstalowane aplikacje → Taskbar Thermals Fix**. Deinstalator odtwarza poprzedni moduł i kopię aplikacji, jeżeli jej plik nie zmienił się od instalacji. Nowszy program zainstalowany przez użytkownika pozostaje; kopia oryginału jest zachowywana w `%ProgramData%\TaskbarThermalsFix`.

## Weryfikacja

- Zainstalowaną aplikację sprawdzono na ASUS ProArt P16 H7606WR / RTX 5070 Ti: start bez odpytywania czujników nieużywanej karty, świeże temperatury przy rzeczywistym zadaniu Direct3D11, powrót GPU do D3 i dalszy odczyt CPU. Przeszło dziesięć kontroli sprzętowych; użytkownik potwierdził widoczność panelu.
- Backend instalatora ma odizolowane testy instalacji, aktualizacji, odtwarzania kopii, odrzucania nieznanych plików i zachowania nowszej aplikacji użytkownika.
- Kontrole wydania sprawdzają sumy plików, zgodność aplikacji w ZIP-ie i instalatorze, prawa autorskie, teksty licencji i dokładne źródła zależności MPL.
- Sprawdzono konfigurację autostartu. Fizyczny restart i logowanie, uśpienie/wznowienie oraz odłączenie GPU przez Eco pozostają odrębnymi testami sprzętowymi; nie są przedstawiane jako wykonane.

## Budowanie

Windows x64, **.NET SDK 8.0.426** z `global.json`, **Windhawk 1.7.3** z kompilatorem/SDK oraz **Inno Setup 6**:

```powershell
.\scripts\build.ps1
.\tests\installer.tests.ps1
.\tests\package.tests.ps1
```

Parametry `-Dotnet`, `-WindhawkPath` i `-InnoCompiler` wskazują narzędzia. Wersje i skróty zależności są przypięte w `vendor/TaskbarThermals/packages.lock.json`. W `dist/` powstają instalator, ZIP aplikacji i `SHA256SUMS.txt`.

## Licencja i autorzy

Nasz moduł zgodności, instalator i nowy kod: **MIT**, copyright 2026 artllex, [LICENSE](LICENSE). Aplikacja zachowuje **licencję MIT i prawa Quenchh**; bazuje na commicie `23207757799d2df6d22f2a42825cea81404ccbde`.

Niezmienione biblioteki zachowują swoje licencje, w tym **MPL-2.0**. Oba pakiety binarne zawierają noty zależności, dokładne odnośniki do źródeł i teksty licencji. Szczegóły: [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Windhawk jest instalowany osobno i nie jest rozpowszechniany w tym pakiecie.
