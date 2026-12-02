class Admin::GroupLicencesIndexResultsComponent < ViewComponent::Base
    def initialize(licences:, show_inactive: false, params: nil, q: nil, implied: {})
        @licences = licences
        @show_inactive = show_inactive
        @q = q
        @implied = implied
    end

    def headers
        headers = [ *explicit_headers, *detail_headers ]
        headers << nil if can_licence? :revoke
        headers
    end

    def field_sets
        @licences.map { |l| { fields: field_set(l), class: class_for(l) } }
    end

    def table_title
        return "Users" if @implied[:group].present?
        return "Groups" if @implied[:user].present?
        "Group Licences"
    end

    def self.can_licence?(implied, helpers, perm, specific = nil)
        implied = implied.map { |k, v| [ k, { id: v.id } ] }.to_h
        return helpers.can? perm, specific if specific.present?
        helpers.can? perm, GroupLicence, **implied
    end

    def can_licence?(perm, specific = nil)
        self.class.can_licence?(@implied, helpers, perm, specific)
    end

    private

    def field_set(l)
        fields = [ *explicit_fields(l), *detail_fields(l) ]
        fields << button(l) if can_licence? :revoke
        fields
    end

    def dull(s)
      "<span class=\"text-gray-500\">#{s}</span>".html_safe
    end

    def class_for(licence)
        return "" unless @show_inactive && can_licence?(:view_details, licence)

        case licence.status
        when :active then "table-success"
        when :future then "table-warning"
        else "table-danger"
        end
    end

    def button(licence)
        return nil if licence.expired? || !can_licence?(:revoke, licence)
        helpers.get_link(licence, licence.revoked? ? :restore : :revoke)
    end

    def dtp(datetime) = datetime.present? ? datetime.to_formatted_s(:long) : dull("Not set")

    def explicit_fields(licence)
        fields = [ licence ]
        fields << helpers.get_link(licence.user, :show) if @implied[:user].blank?
        fields << helpers.get_link(licence.group, :show) if @implied[:group].blank?
        fields
    end

    def explicit_headers
        headers = []
        headers << :user if @implied[:user].blank?
        headers << :group if @implied[:group].blank?
        headers
    end

    def detail_fields(l)
        return [] unless can_licence? :view_details
        return [ nil, nil, nil ] unless can_licence? :view_details, l
        [ dtp(l.started_at), dtp(l.expired_at), l.reason&.truncate(30).presence || dull("Unknown") ]
    end

    def detail_headers
        return [] unless can_licence? :view_details
        [ :start_date, :expiry_date, :reason ]
    end
end
