def seed_user(email, first_name, last_name, groups: [], **attrs)
  user = User.find_or_initialize_by(email: email)
  if user.new_record?
    user.assign_attributes(
      first_name: first_name,
      last_name: last_name,
      password: "Passw0rd",
      password_confirmation: "Passw0rd",
      consented: Date.current,
      profile_completed_at: 1.year.ago,
      **attrs
    )
    user.save!
    groups.each { |group| user.join_group(group) }
    seed_puts "Created #{email}"
  end
  user
end

# Admin
seed_user("admin@bedlamtheatre.co.uk", "Alice", "Admin", groups: [ :admin ])

# Committee members
seed_user("president@bedlamtheatre.co.uk", "Patrick", "Brennan",
  groups: [ :member, "Committee" ], bio: "Current EUTC President.")
seed_user("secretary@bedlamtheatre.co.uk", "Sarah", "Chambers",
  groups: [ :member, "Committee" ], bio: "Secretary and archivist.")
seed_user("business@bedlamtheatre.co.uk", "Tom", "Whitfield",
  groups: [ :member, "Committee" ], bio: "Business manager keeping the books balanced.")
seed_user("tech@bedlamtheatre.co.uk", "Maya", "Patel",
  groups: [ :member, "Committee", "DM Trained", "First Aid Trained" ],
  bio: "Tech manager and resident lighting designer.")
seed_user("productions@bedlamtheatre.co.uk", "Ziggy", "Lockwood",
  groups: [ :member, "Committee", "Productions Manager" ],
  bio: "Making sure all the EUTC productions are running smoothly.")
seed_user("welfare@bedlamtheatre.co.uk", "Jamie", "Ellis",
  groups: [ :member, "Committee", "Welfare Contact" ],
  bio: "Welfare and equalities officer.")

# Regular members
seed_user("alice.jones@sms.ed.ac.uk", "Alice", "Jones",
  groups: [ :member ], bio: "Actress and stage manager.")
seed_user("ben.mackenzie@sms.ed.ac.uk", "Ben", "MacKenzie",
  groups: [ :member, "DM Trained", "Bar Trained" ])
seed_user("chloe.harvey@sms.ed.ac.uk", "Chloe", "Harvey",
  groups: [ :member ], bio: "Director and writer.")
seed_user("david.osei@sms.ed.ac.uk", "David", "Osei",
  groups: [ :member, "First Aid Trained" ])
seed_user("emma.thornton@sms.ed.ac.uk", "Emma", "Thornton",
  groups: [ :member, "Tool Trained" ])
seed_user("finn.obrien@sms.ed.ac.uk", "Finn", "O'Brien",
  groups: [ :member ], bio: "Set designer and builder.")
seed_user("grace.liu@sms.ed.ac.uk", "Grace", "Liu",
  groups: [ :member, "Bar Trained" ])
seed_user("harry.walsh@sms.ed.ac.uk", "Harry", "Walsh",
  groups: [ :member ])
seed_user("isla.ferguson@sms.ed.ac.uk", "Isla", "Ferguson",
  groups: [ :member ], bio: "Costume designer and wardrobe mistress.")

# Life member
seed_user("life@bedlamtheatre.co.uk", "Leslie", "Oldmember",
  groups: [ :"life member" ])

# Claude Code dev testing user
seed_user("unknown_claude@bedlamtheatre.co.uk", "Claude", "Dev", groups: [ :admin ],
  password: (pw = SecureRandom.hex(20)), password_confirmation: pw)
