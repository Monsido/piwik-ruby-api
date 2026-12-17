module Piwik
  class VisitFrequency < ApiModule
    available_methods %W{
      get
    }

    scoped_methods do
      def summary params = {}
        get(defaults.merge(params))
      end
    end
  end
end
