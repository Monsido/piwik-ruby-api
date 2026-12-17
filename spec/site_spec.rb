require 'spec_helper'
describe 'Piwik::Site' do
  before do
    stub_api_calls
  end

  subject { build(:site) }
  its(:main_url) { should eq('http://test.local') }
  its(:name) { should eq('Test Site') }
  its(:config) { should eq({:piwik_url => PIWIK_URL, :auth_token => PIWIK_TOKEN}) }

  it {
    subject.save.should eq(true)
    subject.name = 'Karate Site'
    subject.update.should eq(true)
    subject.destroy.should eq(true)
  }

  describe 'with wrong id' do
    before {Piwik::SitesManager.stub(:call).with('SitesManager.getSiteFromId',{:idSite => 666}, /.*/, /.*/).and_return('<result>0</result>')}

    xit { expect {Piwik::Site.load(666)}.to raise_error }
  end

  it { subject.seo_info.first['rank'].to_i.should eq(7) }

  describe '#annotations' do
    subject { build(:site).annotations }

    it { subject.all.size.should eq(2) }
    it { expect { subject.update(1,{:pattern => 2}) }.not_to raise_error }
    it { expect { subject.delete(1) }.not_to raise_error }
    it { subject.add(:name => 'test', :note => 'meah', :starred => 1).size.should eq(6) }
    it { expect { subject.count_for_dates }.not_to raise_error }

  end

  describe '#visits' do
    subject { build(:site).visits }

    it { subject.summary.should be_a(Piwik::VisitsSummary) }
    it { subject.count.should eq(200) }
    it { subject.actions.should eq(55) }
    it { subject.uniques.should eq(100) }
    it { subject.bounces.should eq(51) }
    it { subject.converted.should eq(0) }
    it { subject.max_actions.should eq(66) }
    it { subject.length.should eq(143952) }
    it { subject.pretty_length.should eq("1 days 15 hours") }
  end

  describe '#actions' do
    subject { build(:site).actions }

    it { subject.summary.should be_a(Piwik::Actions) }
    it { subject.urls.size.should eq(9) }
    it { subject.entry_urls.size.should eq(5) }
    it { subject.exit_urls.size.should eq(5) }
    it { subject.downloads.size.should eq(2) }
    it { subject.outlinks.size.should eq(11) }
    it { subject.outlink('http://mysite.com').exit_nb_visits.should eq(5) }
  end

  describe '#referrers' do
    subject { build(:site).referrers }

    it { subject.websites.size.should eq(27) }
    it { subject.websites_count.should eq(27) }
    it { subject.keywords.size.should eq(10) }
    it { subject.keywords_for_title('A page title').size.should eq(1) }
    it { subject.keywords_for_url('http://mysite.com/page.html').size.should eq(5) }
    it { subject.keywords_count.should eq(207) }
    it { subject.search_engines.size.should eq(7) }
    it { subject.search_engines_count.should eq(7) }
    it { subject.socials.size.should eq(0) }
    it { subject.ai_assistants.size.should eq(3) }
    it { subject.ai_assistants_count.should eq(3) }
    it { subject.ai_assistant_entry_urls(1).size.should eq(2) }
    it { subject.ai_assistant_entry_titles(1).size.should eq(2) }
    it 'passes segment and overrides through to AI assistants' do
      Piwik::Referrers.should_receive(:getAIAssistants)
        .with(hash_including(:idSite => 1, :period => :month, :segment => 'deviceType==smartphone'))
      subject.ai_assistants(:period => :month, :segment => 'deviceType==smartphone')
    end
    it 'sends the subtable id for AI assistant entry pages' do
      Piwik::Referrers.should_receive(:getEntryPageUrlsForAIAssistant).with(hash_including(:idSite => 1, :idSubtable => 2))
      subject.ai_assistant_entry_urls(2)
    end
  end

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

  describe '#row_evolution' do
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
  end

  describe '#goals' do
    subject { build(:site).goals }

    it { subject.all.size.should eq(3) }
    it { subject.load(1).nb_conversions.should eq(82) }
    it { expect { subject.update(1,{:pattern => 2}) }.not_to raise_error }
    it { expect { subject.delete(1) }.not_to raise_error }
    it { expect { subject.add(:name => 'test', 'matchAttribute' => '/', :pattern => '/', :patternType => 1) }.not_to raise_error }
  end

  describe '#transitions' do
    subject { build(:site).transitions }

    it { subject.for_action('name','type').should be_a(Piwik::Transitions::TransitionsForAction) }
    it { subject.for_title('My page title').should be_a(Piwik::Transitions::TransitionsForPageTitle) }
    it { subject.for_url('http://mysite.com').should be_a(Piwik::Transitions::TransitionsForPageUrl) }
    it { subject.translations.size.should eq(32) }
  end

  describe "that exists" do
    before {
      @site = build(:site)
      @site.save
    }
    it { expect {Piwik::Site.load(@site.id)}.to_not raise_error }
  end
end
