# The filters above the board and the backlog, read from the page address.
class StoryFilter
  attr_reader :q, :owner, :epic, :status, :unpointed

  def initialize(params)
    @q, @owner, @epic, @status = %i[q owner epic status].map { |key| params[key].to_s.strip }
    @unpointed = params[:unpointed].present?
  end

  def any? = unpointed || [ q, owner, epic, status ].any?(&:present?)

  def apply(stories)
    stories.select do |s|
      (q.empty? || s.title.downcase.include?(q.downcase)) &&
        (!unpointed || s.points.nil?) &&
        (owner.empty? || (owner == "none" ? s.owner_id.nil? : s.owner_id.to_s == owner)) &&
        (epic.empty? || s.epic_id.to_s == epic) &&
        (status.empty? || s.status == status)
    end
  end
end
