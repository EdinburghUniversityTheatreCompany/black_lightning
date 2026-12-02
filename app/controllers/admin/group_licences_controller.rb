class Admin::GroupLicencesController < AdminController
    include GenericController
    include Admin::GroupLicencesSearchIndex

    load_and_authorize_resource instance_name: :licence

    def base_index_database_query
        filter_licences_query super
    end

    def create
        guard_creation

        respond_to do |format|
            if get_resource.save
                on_create_success

                format.html { redirect_to referrer_url }
            else
                format.html { redirect_to referrer_url }
            end
        end
    end


    def revoke
        @licence.revoke

        if @licence.save
            helpers.append_to_flash(:success, "Revoked the #{@licence.group.name} licence from #{@licence.user.name(current_user)}")
        else
            helpers.append_to_flash(:error, "Could not revoke licence")
        end

        redirect_to(referrer_url)
    end

    def restore
        @licence.restore

        if guard_creation
            if @licence.save
                helpers.append_to_flash(:success, "Restored the #{@licence.group.name} licence to #{@licence.user.name(current_user)}")
            else
                helpers.append_to_flash(:error, "Could not restore licence")
            end
        else
            @licence.revoke
        end

        redirect_to(referrer_url)
    end

    def edit
        @referrer = request.referrer
        super
    end

    def update_redirect_url = params[:referrer] || admin_group_licences_path

    private

    def on_create_success
        username = @licence.user.name(current_user)
        helpers.append_to_flash(:success, "#{username} has been added to the group of #{@licence.group.name}")
    end

    def referrer_url = request.referrer || admin_group_licences_path

    def guard_creation
        uniq = @licence.unique?
        unless uniq
            helpers.append_to_flash(:success, "#{@licence.user.name(current_user)} already has a licence for the #{@licence.group.name} group")
        end

        uniq
    end

    def resource_name
        @resource_name ||= "licence"
    end

    def resource_class
        @resource_class ||= GroupLicence
    end

    def permitted_params
        [ "started_at", "expired_at", "reason" ]
    end

    def permitted_create_params
        [ "group_id", "user_id", *permitted_params ]
    end

    def order_args
        [ "status" "created_at", "started_at" ]
    end
end
