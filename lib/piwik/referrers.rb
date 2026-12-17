module Piwik
  class Referrers < ApiModule
    available_methods %W{
      getReferrerType
      getKeywords
      getKeywordsForPageUrl
      getKeywordsForPageTitle
      getSearchEnginesFromKeywordId
      getSearchEngines
      getKeywordsFromSearchEngineId
      getCampaigns
      getKeywordsFromCampaignId
      getWebsites
      getSocials
      getUrlsForSocial
      getUrlsFromWebsiteId
      getNumberOfDistinctSearchEngines
      getNumberOfDistinctKeywords
      getNumberOfDistinctCampaigns
      getNumberOfDistinctWebsites
      getNumberOfDistinctWebsitesUrls
      getAIAssistants
      getEntryPageUrlsForAIAssistant
      getEntryPageTitlesForAIAssistant
      getNumberOfDistinctAIAssistants
    }
    
    scoped_methods do
      def websites params = {}
        getWebsites(defaults.merge(params))
      end
      
      def websites_count params = {}
        getNumberOfDistinctWebsites(defaults.merge(params)).value
      end
      
      def keywords params = {}
        getKeywords(defaults.merge(params))
      end
      
      def keywords_for_title(title, params = {})
        getKeywordsForPageTitle(defaults.merge(params).merge(:pageTitle => title))
      end
      
      def keywords_for_url(url, params = {})
        getKeywordsForPageUrl(defaults.merge(params).merge(:pageUrl => url))
      end
      
      def keywords_count params = {}
        getNumberOfDistinctKeywords(defaults.merge(params)).value
      end
      
      def search_engines params = {}
        getSearchEngines(defaults.merge(params))
      end
      
      def search_engines_count params = {}
        getNumberOfDistinctSearchEngines(defaults.merge(params)).value
      end

      def socials params = {}
        getSocials(defaults.merge(params))
      end

      def campaigns params = {}
        getCampaigns(defaults.merge(params))
      end

      def ai_assistants params = {}
        getAIAssistants(defaults.merge(params))
      end

      def ai_assistants_count params = {}
        getNumberOfDistinctAIAssistants(defaults.merge(params)).value
      end

      def ai_assistant_entry_urls id_subtable, params = {}
        getEntryPageUrlsForAIAssistant(defaults.merge(params).merge(:idSubtable => id_subtable))
      end

      def ai_assistant_entry_titles id_subtable, params = {}
        getEntryPageTitlesForAIAssistant(defaults.merge(params).merge(:idSubtable => id_subtable))
      end
    end
  end
end

# alias new class name to old one for backwards-compatible API
Piwik::Referers = Piwik::Referrers