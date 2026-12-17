# Matomo visitor insights: design

## Intent

monsido_app needs these Matomo reports: visits from AI assistants, new vs
returning visitors, when visits happen, how long visits last, before/after a
page, a trend line on each row, unique visitors, and a filter on every report.
monsido_app's statistics adapter (`gems/statistics/lib/statistics/adapters/piwika/`)
mostly goes through `Piwik::Site` scopes (`@site.referrers.socials`, …) and
falls back to native calls only where no scope exists. This gem should give the
adapter a `site.`-level way to reach every one of these reports.

## Goals

- Add Matomo's AI assistant referrer endpoints to `Piwik::Referrers`.
- Add `Piwik::Site` scopes and Ruby-friendly methods for VisitFrequency,
  VisitTime, VisitorInterest and row evolution.
- Specs and XML fixtures for every new method, in the existing spec style
  (`stub_api_calls` and `assert_data_integrity`).
- Bump the version to 1.1.0, since this adds features.

## Non-goals

- Before/after a page: already covered by `site.transitions.for_url` / `for_title`.
- Filters: `segment:` already passes through as a param on every call.
- Unique visitors: `site.visits.uniques` already exists. Whether the numbers add
  up across weeks and months depends on settings on the Matomo server, not on
  this gem.
- Changes in monsido_app itself (separate PR).

## Anti-goals

- Changing or renaming any existing method or scope. Existing callers must keep
  working unchanged.

## Constraints

- AI assistant endpoints exist in Matomo `5.x-dev` (`plugins/Referrers/API.php`).
  The production Matomo version must include them, or calls return `Piwik::ApiError`.
- `method_missing` turns snake_case into camelCase, so `get_ai_assistants`
  becomes `getAiAssistants`, which Matomo does not accept. The new scoped
  methods therefore call the exact names (`getAIAssistants`) directly.

## Approaches considered

1. Add the AI assistant endpoints only. The app keeps calling the other
   reports natively.
2. **Chosen:** add the AI assistant endpoints plus `site.` scopes for every
   report on the list. This matches how the adapter already works.
3. Put the shortcuts in monsido_app's adapter. This keeps the gem thin, but the
   shared client then lacks shortcuts.

## Design

### Referrers (`lib/piwik/referrers.rb`)
Add to `available_methods`:
- `getAIAssistants`
- `getEntryPageUrlsForAIAssistant`
- `getEntryPageTitlesForAIAssistant`
- `getNumberOfDistinctAIAssistants`

Scoped:
- `ai_assistants(params = {})`
- `ai_assistant_entry_urls(id_subtable, params = {})`
- `ai_assistant_entry_titles(id_subtable, params = {})`
- `ai_assistants_count(params = {})`, which returns `.value`

### VisitFrequency (`lib/piwik/visit_frequency.rb`) → `site.frequency`
- `summary(params = {})`, which calls `get` and returns metrics such as
  `nb_visits_returning`, `nb_visits_new` and friends.

### VisitTime (`lib/piwik/visit_time.rb`) → `site.visit_time`
- `per_local_time`
- `per_server_time`
- `by_day_of_week`

### VisitorInterest (`lib/piwik/visitor_interest.rb`) → `site.visitor_interest`
- `per_visit_duration`
- `per_page`
- `by_days_since_last`
- `by_visit_count`

### Row evolution → `site.row_evolution(api_module, api_action, params = {})`
- An instance method on `Site` that calls
  `Piwik::API.getRowEvolution(idSite:, period: :day, date: 'last30', apiModule:, apiAction:, **params)`.
- It is defined on `Site` rather than as an `api_scope :api` scope, because a
  `site.api` scope would expose the whole API module under an unclear name.
- Pass `label:` in params to get the trend for a single row.

### Site (`lib/piwik/site.rb`)
```ruby
api_scope :frequency, :class_name => 'VisitFrequency'
api_scope :visit_time
api_scope :visitor_interest
```

## Left to the builder

- Fixture XML content: use realistic Matomo-shaped output for each new endpoint.
- The default `date` for row evolution (`last30` proposed).
