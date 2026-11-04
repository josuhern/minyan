class UsersDB
  def initialize
    puts self.fillBasicUsers
  end

  def fillBasicUsers
    rootSite = Synagogue.new
    rootSite.name = "Island Synagogue"
    rootSite.address = "8685 SE 47th St, Mercer Island, WA 98040"
    rootSite.phone = "206 275 1539"
    rootSite.save!()

    root = UserType.new
    admin = UserType.new
    user = UserType.new
    atencion = UserType.new

    root.name = "Root"
    admin.name = "Admin"
    user.name = "User"

    root.save!()
    admin.save!()
    user.save!()

    userDev = User.new
    userDev.name = 'Josue'
    userDev.lastname = 'Hernandez Mateo'
    userDev.email = 'yhoshua6@gmail.com'
    userDev.password = '123456'
    userDev.password_confirmation = '123456'
    userDev.active = true
    userDev.user_type = root
    userDev.synagogue = rootSite
    userDev.save!()

    return "OK"
  end
end