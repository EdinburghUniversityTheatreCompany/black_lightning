module UserJoinGroupReversePolyfill
  def join_group(group)
    group = Group.resolve(group)
    GroupLicence.create!(group: group, user: self, started_at: 1.years.ago, reason: "test polyfill") unless in_group?(group)
  end
end
User.prepend(UserJoinGroupReversePolyfill)
