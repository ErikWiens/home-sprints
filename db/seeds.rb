# Sample data for trying the app on your own computer. It never loads in
# production, and does nothing if there are already people in the database.
return if !Rails.env.development? || User.exists?

home = Board.home
alex, sam = %w[Alex Sam].map do |name|
  User.create!(name: name, email_address: "#{name.downcase}@example.com", password: "sample-password")
end
kitchen, paper, garden, house, car = [ "Kitchen refresh", "Paperwork", "Garden", "House upkeep", "Car" ].map { |n| home.epics.create!(name: n) }

add = lambda do |sprint, title, epic, points = nil, owner = nil|
  home.stories.create!(sprint: sprint, title: title, epic: epic, points: points, owner: owner)
end

first = home.add_sprint!
add.(first, "Find the property survey", paper, 2, sam)
add.(first, "Get three quotes for the countertops", kitchen, 5, alex)
home.start_next_sprint!(closing: nil, goal: "Find our feet")
first.reload.update!(starts_on: 14.days.ago.to_date)
survey = first.stories.first
survey.update!(status: :done)
survey.update_columns(completed_at: 9.days.ago)

second = home.add_sprint!
paint = add.(second, "Choose cabinet paint color", kitchen, 2, sam)
insurance = add.(second, "Update beneficiaries on life insurance", paper, 3, sam)
add.(second, "Draft questions for the estate lawyer", paper, 5)
add.(second, "Book the boiler service", house, 1, alex)
home.start_next_sprint!(closing: first, goal: "Get the kitchen quotes moving")
first.reload.update!(closed_on: 7.days.ago.to_date)
second.reload.update!(starts_on: 7.days.ago.to_date)
paint.reload.update!(status: :done)
paint.update_columns(completed_at: 2.days.ago)
insurance.reload.update!(status: :doing)
Story.find_by!(title: "Get three quotes for the countertops").update!(status: :waiting)

third, fourth = home.add_sprint!, home.add_sprint!
add.(third, "Meet with the estate lawyer", paper, 5)
add.(third, "Order cabinet hardware samples", kitchen, 2, sam)
add.(third, "Replace the hallway smoke detector", house, nil, alex)
add.(fourth, "Plan the raised beds", garden, 3, sam)
add.(fourth, "Measure for under-cabinet lighting", kitchen)
add.(nil, "Scan and file the house documents", paper, 8)
add.(nil, "Compare home insurance renewals", paper, nil, sam)
add.(nil, "Get the side gate rehung", garden)
add.(nil, "Decide whether to keep the second car", car)

# A side project that only Alex can see.
podcast = Board.create!(name: "Podcast", creator: alex)
launch = podcast.epics.create!(name: "Launch")
pilot = podcast.add_sprint!
podcast.stories.create!(title: "Record the pilot episode", sprint: pilot, epic: launch, points: 8, owner: alex)
podcast.start_next_sprint!(closing: nil, goal: "Have something to play for a friend")
podcast.stories.create!(title: "Choose a hosting service", epic: launch)
podcast.stories.create!(title: "Commission cover art", epic: launch, points: 2)
