require "io/console"

namespace :users do
  ask_password = lambda do
    password = $stdin.getpass("Password (at least 10 characters): ")
    abort "The passwords don't match." unless password == $stdin.getpass("Same password again: ")
    password
  end

  desc "Add a person who can sign in"
  task add: :environment do
    print "Name: "
    name = $stdin.gets.to_s.strip
    print "Email: "
    email = $stdin.gets.to_s.strip
    user = User.new(name: name, email_address: email, password: ask_password.call)
    user.save ? puts("#{user.name} can now sign in.") : abort(user.errors.full_messages.to_sentence)
  end

  desc "Set a new password for someone who is locked out, and sign out their devices"
  task password: :environment do
    print "Email: "
    user = User.find_by(email_address: $stdin.gets.to_s.strip.downcase) || abort("Nobody has that email.")
    abort(user.errors.full_messages.to_sentence) unless user.update(password: ask_password.call)
    user.sessions.destroy_all
    puts "Password changed."
  end
end
