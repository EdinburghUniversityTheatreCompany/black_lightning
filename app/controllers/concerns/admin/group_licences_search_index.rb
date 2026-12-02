module Admin::GroupLicencesSearchIndex
    include ActiveSupport::Concern

    private

    def show_inactive
        params[:show_inactive] == "1"
    end

    def params_has_details
        params.dig(:q, :reason_cont).present? || show_inactive
    end

    def filter_licences_query(result, paginate: false)
        result = result.includes(:user, :group)
        result = result.accessible_by(current_ability, :show)
        result = result.active unless show_inactive
        result = result.accessible_by(current_ability, :view_details) if params_has_details
        result = result.page(params[:page]).per(items_per_page) if paginate
        result
    end

    def ransack_licences(base)
        @q = base.ransack(params[:q], auth_object: current_ability)
        filter_licences_query(@q.result, paginate: true)
    end

    def respond_to_search
        respond_to do |format|
          format.html
          format.turbo_stream { render "shared/pages/index" }
        end
    end
end
