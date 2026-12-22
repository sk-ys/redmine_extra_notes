module ExtraNotes
  module IssuesControllerPatch
    def self.included(base)
      base.before_action :remember_extra_note_journal_ids, only: [:create, :update]
      base.after_action :save_extra_note, only: [:create, :update]
      base.send(:private, :remember_extra_note_journal_ids, :save_extra_note)
    end

    private

    def remember_extra_note_journal_ids
      @extra_note_journal_ids = @issue&.journals&.pluck(:id) || []
    end

    def save_extra_note
      return unless @issue&.project
      extra_note_type = ExtraNotesHelper.extra_note_type_param(params)
      return if extra_note_type.nil?
      return unless User.current.allowed_to?(:add_extra_notes, @issue.project) || User.current.allowed_to?(:edit_extra_notes, @issue.project)

      last_journal = @issue.journals
        .where.not(id: @extra_note_journal_ids)
        .order(:id)
        .last
      return unless last_journal

      note_type_id = extra_note_type.presence
      if note_type_id && ExtraNotesHelper.enabled_note_types.any? { |type| type['id'] == note_type_id }
        attr = ExtraJournalAttribute.find_or_initialize_by(journal_id: last_journal.id)
        attr.note_type = note_type_id
        attr.save!
      else
        last_journal.extra_attribute&.destroy
      end
    end
  end
end

IssuesController.include ExtraNotes::IssuesControllerPatch
