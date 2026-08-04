# Задача на разработку: Stapaka

## Описание функциональности
Sports quiz, offline, local JSON. Facebook-compliant build.

## Информация о проекте
- **Название проекта:** stapaka
- **Bundle ID:** com.stapakaapp.mobinx
- **Название приложения:** Stapaka
- **Flagsmith Key:** EjXqvBD5F4LAnMzPWCocS6

## Текущая структура
- `lib/main.dart` — точка входа
- `lib/initial_page.dart` — сплэш + роутинг
- `lib/flag_service.dart` — Flagsmith
- `lib/location_service.dart` — определение страны по IP
- `lib/webview_page.dart` — WebView

---

## Инструкции для AI-ассистента

Разработай полноценное функциональное Flutter-приложение "Stapaka" со следующим функционалом:

Sports quiz, offline, local JSON. Facebook-compliant build.

### Обязательные требования

1. **Полноценная реализация** — никаких заглушек, TODO и временных решений. Код production-ready.
2. **Проверка качества** — после написания кода запусти `flutter analyze` и `flutter test`, исправь ВСЕ ошибки и предупреждения.
3. **Проверка UI** — никаких overflow, всё что нужно обёрнуто в SingleChildScrollView, адаптив под разные экраны, нормальный контраст текста.
4. **Архитектура** — используй существующую структуру, НЕ ломай логику flag_service.dart / location_service.dart / initial_page.dart. Разделяй код на файлы, виджеты и сервисы, не пиши всё в одном файле.
5. **UI/UX** — Material Design 3, современный вид, все тексты на английском.
6. **Тестирование** — приложение должно компилироваться и запускаться без runtime-ошибок.

### Процесс

1. Изучи структуру проекта и требования
2. Составь план реализации
3. Реализуй
4. Проверь `flutter analyze` / `flutter test`
5. Исправь найденное
6. Финальная проверка сборки

---
*Файл сгенерирован скриптом bootstrap_flutter_app.ps1*