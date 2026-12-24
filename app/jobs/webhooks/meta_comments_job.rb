class Webhooks::MetaCommentsJob < MutexApplicationJob
  queue_as :default
  # Longer than the request to Meta that a new conversation can wait for
  LOCK_TIMEOUT = 20.seconds
  retry_on LockAcquisitionError, wait: 2.seconds, attempts: 12

  def perform(object, entry_id, value)
    comment = MetaComments::WebhookDispatcher::COMMENT_ADAPTERS.fetch(object).new(entry_id, value)

    # Two first comments by the same person would otherwise open two conversations.
    key = format(::Redis::Alfred::META_COMMENT_MUTEX, entry_id: entry_id, sender_id: comment.sender_id)
    with_lock(key, LOCK_TIMEOUT) do
      MetaComments::CreateMessageService.new(comment).perform
    end
  end
end
