class SettingsController < ApplicationController
  def update
    setting = Setting.current
    if setting.update(params.expect(setting: [ :sprint_length_days ]))
      back notice: "Sprint length changed, from the next sprint"
    else
      back alert: problems(setting)
    end
  end
end
