require 'spec_helper'
describe 'Piwik::Referrers' do
  before {
    stub_api_calls
  }
  
  let(:params) { {:idSite => 1, :period => 'day', :date => 'yesterday'} }
  subject { Piwik::Referrers }
  
  describe "#get_keywords" do
    assert_data_integrity(:get_keywords, :size => 10)
  end
  
  describe "#get_campaigns" do
    it { subject.get_campaigns(params).size.should eq(0) }
    it { subject.get_campaigns(params).empty?.should eq(true) }
  end
  
  describe "#get_referrer_type" do
    assert_data_integrity(:get_referrer_type, :size => 3)
  end
  
  describe "#get_number_of_distinct_keywords" do
    assert_value_integrity(:get_number_of_distinct_keywords, :value => 207)
  end
  
  describe "#get_number_of_distinct_search_engines" do
    assert_value_integrity(:get_number_of_distinct_search_engines, :value => 7)
  end
  
  describe "#get_number_of_distinct_websites" do
    assert_value_integrity(:get_number_of_distinct_websites, :value => 27)
  end
  
  describe "#get_search_engines" do
    assert_data_integrity(:get_search_engines, :size => 7)
  end
  
  describe "#get_socials" do
    it { subject.get_socials(params).size.should eq(0) }
  end
  
  describe "#get_urls_for_social" do
    it { subject.get_urls_for_social(params).size.should eq(0) }
  end

  describe "#getAIAssistants" do
    assert_data_integrity(:getAIAssistants, :size => 3)
  end

  describe "#getEntryPageUrlsForAIAssistant" do
    assert_data_integrity(:getEntryPageUrlsForAIAssistant, :size => 2)
  end

  describe "#getEntryPageTitlesForAIAssistant" do
    assert_data_integrity(:getEntryPageTitlesForAIAssistant, :size => 2)
  end

  describe "#getNumberOfDistinctAIAssistants" do
    it { subject.getNumberOfDistinctAIAssistants(params).value.to_i.should eq(3) }
  end
end
