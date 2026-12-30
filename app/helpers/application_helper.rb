module ApplicationHelper
  def nav_link(label, path)
    link_to label, path, "aria-current": (current_page?(path) ? "page" : nil)
  end

  def short_date(date) = date.strftime("%b %-d")

  def points_total(stories) = pluralize(stories.sum { |s| s.points || 0 }, "point")

  def board_people(board) = board.users.order(:name).pluck(:name, :id)

  def board_audience(board)
    if board.home? then "everyone"
    elsif board.private? then "only you"
    else "shared"
    end
  end

  # Moves offered for a story, given the stories shown around it.
  def move_options(story, shown, sprints)
    i = shown.index(story)
    options = []
    options << [ "Top of list", "before:#{shown.first.id}" ] if i > 0
    options << [ "Up one", "before:#{shown[i - 1].id}" ] if i > 0
    options << [ "Down one", "after:#{shown[i + 1].id}" ] if i < shown.size - 1
    options + list_options(story, sprints)
  end

  def list_options(story, sprints)
    lists = sprints.map { |s| [ s.name, "list:#{s.id}", s.id ] } << [ "Backlog", "list:backlog", nil ]
    lists.reject { |_, _, id| id == story.sprint_id }.map { |label, value, _| [ label, value ] }
  end

  def event_text(event)
    from, to = event.from_value, event.to_value
    case event.kind
    when "file_added" then "added #{to}"
    when "file_removed" then "removed #{to}"
    when "file_restored" then "restored #{to}"
    when "created" then "added this story"
    when "board" then "moved it to another board"
    when "carried" then "carried it from #{from} to #{to}"
    when "sprint" then "moved it from #{from} to #{to}"
    when "status" then "changed status from #{from} to #{to}"
    when "points" then to ? (from ? "changed points from #{from} to #{to}" : "set points to #{to}") : "cleared the points (was #{from})"
    when "owner" then to ? "assigned it to #{to}" : "unassigned it (was #{from})"
    when "epic" then to ? "put it in #{to}" : "took it out of #{from}"
    when "title" then "renamed it from “#{from}”"
    when "description" then "edited the description"
    end
  end
end
