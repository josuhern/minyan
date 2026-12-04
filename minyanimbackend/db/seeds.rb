# Initial data: one synagogue, the three user types the app relies on
# ("Root", "Admin", "User"), and a Root account to sign in with (password "minyanim-root").
# Loaded by `bin/rails db:seed` (and by `db:prepare` when it creates the database).
root_site = Synagogue.create!(
  name: "Island Synagogue",
  address: "8685 SE 47th St, Mercer Island, WA 98040",
  phone: "206 275 1539"
)

root = UserType.create!(name: "Root")
UserType.create!(name: "Admin")
UserType.create!(name: "User")

User.create!(
  name: "Josue",
  lastname: "Hernandez Mateo",
  email: "yhoshua6@gmail.com",
  password: "minyanim-root",
  password_set_at: Time.current,
  active: true,
  user_type: root,
  synagogue: root_site
)
