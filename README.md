# AutodocFeed

Тестовое задание — iOS-приложение ленты новостей на базе публичного API Autodoc (`https://webapi.autodoc.ru/api/news`). Поддерживает iPhone и iPad в одной сборке (universal), двухколоночный интерфейс на планшете, пагинацию и офлайн-кэш прочитанных статей.

## Демо

### iPhone

<!-- Сюда добавить гифку с iPhone -->
<p align="center">
  <img src="docs/iPhoneDemo.png" alt="Демонстрация на iPhone" width="320" />
</p>

<p align="center">
  <img src="docs/iPhoneDemo2.png" alt="Демонстрация на iPhone" width="320" />
</p>

### iPad

<!-- Сюда добавить гифку с iPad -->
<p align="center">
  <img src="docs/iPadDemo.png" alt="Демонстрация на iPad" width="720" />
</p>

## Стек

- **Swift 5**, **UIKit**, iOS 18+
- **Concurrency:** `async/await`, акторы, `@MainActor`
- **Архитектура:** MVVM + Coordinator, DI через конструктор (`AppDependencies`)
- **UI:** `UICollectionView` c compositional layout, `UISplitViewController` (`doubleColumn`), zoom-transition (iOS 18 `preferredTransition = .zoom`)
- **Сеть:** `URLSession` + собственный `HTTPClient` поверх `Endpoint`
- **Хранилище:** двухуровневый кэш изображений (`NSCache` + Caches-директория), in-memory кэш полных статей
- **Локализация:** `Localizable.xcstrings` (String Catalog)
- **Тесты:** XCTest + `MockURLProtocol`, моки сервисов и кэшей

Никаких сторонних зависимостей — только системные фреймворки.

## Особенности

- **HTML Reader.** Тексты статей приходят с бэкенда как HTML. Рендерятся через нативный `NSAttributedString(data:options:)`, обёрнутый в собственный `HTMLRenderer`: подмешивается `<style>` с системным шрифтом, после парсинга шрифты WebKit заменяются на `UIFont.systemFont` c поддержкой **Dynamic Type**, цвет обычного текста приводится к `.label` (иначе ломается dark mode), ссылки сохраняют свой стиль. При сбое парсинга — фолбэк на `stripTags` вместо пустого экрана.
- **Адаптивный интерфейс.** На iPad и iPhone в landscape — split-view со списком слева и деталью справа; при схлопывании в compact — push с zoom-анимацией «растущей из ячейки». Стартовое состояние secondary-колонки — плейсхолдер.
- **Пагинация** страницами по API, `PagingFooterView` со спиннером/сообщением об ошибке и ретраем.
- **Дедупликация запросов изображений** — параллельные обращения к одному URL разделяют один `Task`.
- **Устойчивость к ошибкам сети** — локализованные сообщения через `APIError+Localization`, overlay-вьюхи для состояний loading/empty/error.
- **Тестируемость:** все зависимости за протоколами (`HTTPClient`, `NewsServiceProtocol`, `ImageCaching`, `ArticleCaching`, `ImageLoading`), сетевой слой покрывается через `URLProtocol`-мок.

## Структура проекта

```
AutodocFeed/
├── App/              — AppDelegate, SceneDelegate, Coordinator, DI-контейнер
├── Networking/       — HTTPClient, Endpoint, NewsService, декодирование дат
├── Models/           — NewsItem, NewsResponse, NewsArticleDetail
├── Caching/          — ImageCache (actor), ImageLoader, ArticleCache
├── Scenes/
│   ├── NewsList/     — список, ячейка, layout, view model
│   └── NewsDetail/   — деталь статьи, HTML-рендер, плейсхолдер
├── Common/           — HTMLRenderer, AsyncImageView, StateViews, форматтеры
└── Resources/        — Localizable.xcstrings
```

## Запуск

1. Открыть `AutodocFeed.xcodeproj` в Xcode 16+.
2. Выбрать схему `AutodocFeed` и симулятор iPhone или iPad на iOS 18+.
3. `Cmd+R`.

Тесты: `Cmd+U` (цель `AutodocFeedTests`).
