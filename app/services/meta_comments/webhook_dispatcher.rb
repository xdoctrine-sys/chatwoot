# Picks the new comments out of a Meta webhook and hands each one to its own job.
class MetaComments::WebhookDispatcher
  # Our own replies come back as webhooks. The delay lets the reply request store its comment id first,
  # so the job recognises the reply instead of adding it twice.
  PROCESSING_DELAY = 2.seconds
  COMMENT_ADAPTERS = {
    'page' => MetaComments::FacebookComment,
    'instagram' => MetaComments::InstagramComment
  }.freeze

  pattr_initialize [:object!, :entries!]

  def self.enabled?
    GlobalConfigService.load('ENABLE_META_COMMENTS', false).present?
  end

  def perform
    adapter = COMMENT_ADAPTERS[object]
    return if adapter.blank? || !self.class.enabled?

    entries.each do |entry|
      Array(entry['changes']).each do |change|
        next unless adapter.new_comment?(change)

        Webhooks::MetaCommentsJob.set(wait: PROCESSING_DELAY).perform_later(object, entry['id'].to_s, change['value'].to_h)
      end
    end
  end
end
