# Matomo Visitor Insights Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Expose Matomo's AI assistant referrer reports plus `Piwik::Site` shortcuts for visit frequency, visit time, visitor interest and row evolution.

**Architecture:** Each Matomo module is a `Piwik::ApiModule` subclass with `available_methods` (native) and `scoped_methods` (Ruby-friendly, using `defaults` which injects `idSite`). `Piwik::Site` exposes modules through `api_scope`. Specs stub HTTP through `stub_api_calls`, which serves `spec/files/<Module.method>.xml`.

**Tech Stack:** Ruby 4.0, ActiveSupport 8, RSpec 3 (`should` syntax enabled), xml-simple.

**Spec:** `docs/superpowers/specs/2026-12-17-matomo-visitor-insights-design.md`

## Global Constraints

- Do not change or rename any existing method or scope.
- Scoped methods merge as `defaults.merge(params)`, following the existing pattern, so callers can override `period`/`date`/`segment`.
- Call AI methods by exact Matomo names (`getAIAssistants`), never through snake_case `method_missing`.
- Version: `1.0.16` → `1.1.0` in `lib/piwik/version.rb`.
- Full suite command: `bundle exec rspec`. Baseline: 378 examples, 0 failures, 2 pending.

## Review Focus

- `segment:` passed to a new scoped method must reach the API call. Pin it with a `should_receive(...).with(hash_including(:segment => ...))` test in Task 1 and Task 2.
- A caller-supplied `period`/`date` must override the defaults. Covered by the same `hash_including` tests.
- `site.row_evolution` must send `apiModule`/`apiAction` and the site's `idSite`, and a `label` passed in params must win. Tested in Task 3.
- Snake_case `Piwik::Referrers.get_ai_assistants` is a known limitation (the design doc's Constraints section). It goes in the README note, with no code change.
- An AI assistants response with zero rows returns an empty collection, not an error. The fixture-free `getNumberOfDistinctAIAssistants` returns `.value`. Covered by the fixtures in Task 1.

---

### Task 0: Toolchain fix (DONE, commit `3bd63a3`)

Added `ostruct` as a runtime dependency, moved to RSpec 3 with `should` syntax, and the suite is green.

### Task 1: AI assistant referrers

**Files:**
- Modify: `lib/piwik/referrers.rb`
- Create: `spec/files/Referrers.getAIAssistants.xml` (3 rows, labels `ChatGPT`, `Perplexity`, `Gemini`, each with `nb_visits`, `nb_uniq_visitors`, `nb_actions`, `idsubdatatable`)
- Create: `spec/files/Referrers.getEntryPageUrlsForAIAssistant.xml` (2 rows, `label` = URL, `nb_visits`)
- Create: `spec/files/Referrers.getEntryPageTitlesForAIAssistant.xml` (2 rows, `label` = title, `nb_visits`)
- Create: `spec/files/Referrers.getNumberOfDistinctAIAssistants.xml` (`<result>3</result>`)
- Test: `spec/referrers_spec.rb`, `spec/site_spec.rb` (`#referrers` block)

**Interfaces:**
- Produces native methods: `Piwik::Referrers.getAIAssistants`, `.getEntryPageUrlsForAIAssistant`, `.getEntryPageTitlesForAIAssistant`, `.getNumberOfDistinctAIAssistants`
- Produces scoped methods: `ai_assistants(params = {})`, `ai_assistant_entry_urls(id_subtable, params = {})`, `ai_assistant_entry_titles(id_subtable, params = {})` (both send `:idSubtable => id_subtable`), `ai_assistants_count(params = {}) -> Integer` (`.value`)

- [ ] **Step 1: Write failing tests**

In `spec/referrers_spec.rb`:
- `assert_data_integrity(:getAIAssistants, :size => 3)`
- `assert_data_integrity(:getEntryPageUrlsForAIAssistant, :size => 2)`
- `assert_data_integrity(:getEntryPageTitlesForAIAssistant, :size => 2)`

In `spec/site_spec.rb` `#referrers`:
```ruby
it { subject.ai_assistants.size.should eq(3) }
it { subject.ai_assistants_count.should eq(3) }
it { subject.ai_assistant_entry_urls(1).size.should eq(2) }
it { subject.ai_assistant_entry_titles(1).size.should eq(2) }
it 'passes segment and overrides through' do
  Piwik::Referrers.should_receive(:getAIAssistants)
    .with(hash_including(:idSite => 1, :period => :month, :segment => 'deviceType==smartphone'))
  subject.ai_assistants(:period => :month, :segment => 'deviceType==smartphone')
end
```

- [ ] **Step 2:** `bundle exec rspec spec/referrers_spec.rb spec/site_spec.rb` → FAIL (NoMethodError)
- [ ] **Step 3:** Add the four names to `available_methods`, add the scoped methods, and create the fixtures.
- [ ] **Step 4:** Same command → PASS. Then `bundle exec rspec` → all green.
- [ ] **Step 5:** Commit `Add Matomo AI assistant referrer reports`

### Task 2: Site scopes for frequency, visit time, visitor interest

**Files:**
- Modify: `lib/piwik/visit_frequency.rb`, `lib/piwik/visit_time.rb`, `lib/piwik/visitor_interest.rb`, `lib/piwik/site.rb`
- Test: `spec/site_spec.rb` (new `#frequency`, `#visit_time`, `#visitor_interest` blocks). The existing fixtures are reused.

**Interfaces:**
- `site.frequency` (`api_scope :frequency, :class_name => 'VisitFrequency'`): `summary(params = {})` → `get`
- `site.visit_time` (`api_scope :visit_time`): `per_local_time` → `getVisitInformationPerLocalTime`, `per_server_time` → `getVisitInformationPerServerTime`, `by_day_of_week` → `getByDayOfWeek`. Each takes `(params = {})`.
- `site.visitor_interest` (`api_scope :visitor_interest`): `per_visit_duration` → `getNumberOfVisitsPerVisitDuration`, `per_page` → `getNumberOfVisitsPerPage`, `by_days_since_last` → `getNumberOfVisitsByDaysSinceLast`, `by_visit_count` → `getNumberOfVisitsByVisitCount`. Each takes `(params = {})`.

- [ ] **Step 1: Write failing tests**
```ruby
describe '#frequency' do
  subject { build(:site).frequency }
  it { subject.summary.should be_a(Piwik::VisitFrequency) }
  it { subject.summary.nb_visits_returning.should eq(0) }
end
describe '#visit_time' do
  subject { build(:site).visit_time }
  it { subject.per_local_time.size.should eq(8) }
  it { subject.per_server_time.size.should eq(5) }
  it { subject.by_day_of_week.size.should eq(7) }
end
describe '#visitor_interest' do
  subject { build(:site).visitor_interest }
  it { subject.per_visit_duration.size.should eq(10) }
  it { subject.per_page.size.should eq(10) }
  it { subject.by_days_since_last.size.should eq(15) }
  it { subject.by_visit_count.size.should eq(14) }
  it 'passes segment through' do
    Piwik::VisitorInterest.should_receive(:getNumberOfVisitsPerVisitDuration)
      .with(hash_including(:idSite => 1, :segment => 'visitorType==new'))
    subject.per_visit_duration(:segment => 'visitorType==new')
  end
end
```
If `summary` returns a `Piwik::VisitFrequency::Get` (the `ApiResponse` subclass), match whatever `site.visits.summary` asserts in the same spec, and adjust the `be_a` to the real class.

- [ ] **Step 2:** `bundle exec rspec spec/site_spec.rb` → FAIL
- [ ] **Step 3:** Add the `scoped_methods` blocks and the three `api_scope` lines (placed after `api_scope :events`).
- [ ] **Step 4:** `bundle exec rspec` → all green
- [ ] **Step 5:** Commit `Add Site scopes for visit frequency, time and interest`

### Task 3: Row evolution on Site, version bump, README

**Files:**
- Modify: `lib/piwik/site.rb`, `lib/piwik/version.rb`, `README.md` (short "Visitor insights" usage section listing the new `site.` methods, plus the snake_case AI note)
- Test: `spec/site_spec.rb`

**Interfaces:**
- `Piwik::Site#row_evolution(api_module, api_action, params = {})`. It calls `Piwik::API.getRowEvolution({ :idSite => id, :period => :day, :date => 'last30', :apiModule => api_module, :apiAction => api_action }.merge(params))`, using `config` for `piwik_url`/`auth_token` only if `params` lacks them. Match how other `Site` instance methods pass config, or skip config if they don't.

- [ ] **Step 1: Write failing test**
```ruby
it 'requests row evolution for the site' do
  Piwik::API.should_receive(:getRowEvolution).with(hash_including(
    :idSite => 1, :period => :day, :date => 'last30',
    :apiModule => 'Referrers', :apiAction => 'getAIAssistants', :label => 'ChatGPT'))
  build(:site).row_evolution('Referrers', 'getAIAssistants', :label => 'ChatGPT')
end
it 'lets params override defaults' do
  Piwik::API.should_receive(:getRowEvolution).with(hash_including(:period => :week, :date => 'last12'))
  build(:site).row_evolution('VisitTime', 'getByDayOfWeek', :period => :week, :date => 'last12')
end
```
- [ ] **Step 2:** `bundle exec rspec spec/site_spec.rb` → FAIL
- [ ] **Step 3:** Implement the method, bump `VERSION = "1.1.0"`, and add the README section.
- [ ] **Step 4:** `bundle exec rspec` → all green
- [ ] **Step 5:** Commit `Add Site#row_evolution and bump to 1.1.0`
