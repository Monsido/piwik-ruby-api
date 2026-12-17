module Piwik
  class VisitTime < ApiModule
    available_methods %W{
      getVisitInformationPerLocalTime
      getVisitInformationPerServerTime
      getByDayOfWeek
    }

    scoped_methods do
      def per_local_time params = {}
        getVisitInformationPerLocalTime(defaults.merge(params))
      end

      def per_server_time params = {}
        getVisitInformationPerServerTime(defaults.merge(params))
      end

      def by_day_of_week params = {}
        getByDayOfWeek(defaults.merge(params))
      end
    end
  end
end
