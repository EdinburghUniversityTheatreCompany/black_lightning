class Admin::GroupLicencesIndexComponent < ViewComponent::Base
    def initialize(url:, q: nil, results_partial: nil, implied: {})
        @q = q
        @results_partial = results_partial.presence || "index_results"
        @url = url
        @implied = implied
        @new_licence = GroupLicence.new
    end

    def add_title
        return "Add User" if @implied[:group].present?
        return "Add Group" if @implied[:user].present?
        "Add User to Group"
    end

    def add_user_style
        if @implied[:group]&.name&.downcase == "member"
            return :member if helpers.current_ability.can? :create, User
            return :member_noperms
        end

        :normal if can_licence? :create
    end

    def explicit_form_fields(f)
        s = ""
        s << user_form_field(f)
        s << group_form_field(f)
        s << f.input(:expired_at, class: "form-control", label: "Expired At")
        s << f.input(:started_at, class: "form-control", label: "Started At", hint: "Defaults to the current time if left unset.")
        s << f.input(:reason, as: :string)
        s.html_safe
    end

    def can_licence?(perm, specific = nil)
        Admin::GroupLicencesIndexResultsComponent.can_licence?(@implied, helpers, perm, specific)
    end

    def search_fields
        {
            **explicit_search_fields,
            **detail_search_fields
        }
    end

    private

    def user_form_field(f)
        if @implied[:user].blank?
            f.input :user_id, collection: User.order_by_last_name_first, required: true
        else
            f.hidden_field :user_id, value: @implied[:user].id
        end
    end

    def group_form_field(f)
        if @implied[:group].blank?
            f.input :group_id, collection: Group.accessible_by(helpers.current_ability, :add_user), required: true
        else
            f.hidden_field :group_id, value: @implied[:group].id
        end
    end

    def explicit_search_fields
        fields = {}
        fields[:user_full_name_cont] = { slug: "defaults.user_full_name" } if @implied[:user].blank?
        fields[:group_name_cont] = { slug: "defaults.group" } if @implied[:group].blank?
        fields
    end

    def detail_search_fields
        return {} unless can_licence? :view_details
        {
            reason_cont: { slug: "defaults.reason" },
            show_inactive: { slug: "defaults.show_inactive", type: :boolean }
        }
    end
end
