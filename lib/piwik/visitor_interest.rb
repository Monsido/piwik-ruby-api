module Piwik
  class VisitorInterest < ApiModule
    available_methods %W{
      getNumberOfVisitsPerVisitDuration
      getNumberOfVisitsPerPage
      getNumberOfVisitsByDaysSinceLast
      getNumberOfVisitsByVisitCount
    }

    scoped_methods do
      def per_visit_duration params = {}
        getNumberOfVisitsPerVisitDuration(defaults.merge(params))
      end

      def per_page params = {}
        getNumberOfVisitsPerPage(defaults.merge(params))
      end

      def by_days_since_last params = {}
        getNumberOfVisitsByDaysSinceLast(defaults.merge(params))
      end

      def by_visit_count params = {}
        getNumberOfVisitsByVisitCount(defaults.merge(params))
      end
    end
  end
end
