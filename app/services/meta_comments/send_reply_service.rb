# Publishes an agent's message as a reply under the customer's comment.
class MetaComments::SendReplyService < Base::SendOnChannelService
  INVALID_TOKEN_ERROR_CODE = 190

  private

  def channel_class
    Channel::FacebookPage
  end

  def perform_reply
    error = publishing_error
    return fail_message(error) if error

    publish
  rescue StandardError => e
    ChatwootExceptionTracker.new(e, account: message.account, user: message.sender).capture_exception
    fail_message(e.message)
  end

  # The reply is public, so only a person may publish it: no greeting, bot or automation.
  def publishing_error
    return I18n.t('errors.meta_comments.disabled') unless MetaComments::WebhookDispatcher.enabled?
    return I18n.t('errors.meta_comments.automatic_message') unless message.sender.is_a?(User)

    I18n.t('errors.meta_comments.attachments') if message.attachments.present?
  end

  def publish
    response = MetaComments::GraphClient.new(channel).post("#{target_comment_id}/#{reply_edge}", message: message.outgoing_content)
    body = response.parsed_response
    return message.update!(source_id: body['id']) if response.success? && body['id'].present?

    error = body['error'] || {}
    channel.authorization_error! if error['code'] == INVALID_TOKEN_ERROR_CODE
    fail_message("#{error['code']} - #{error['message']}")
  end

  def target_comment_id
    message.content_attributes['in_reply_to_external_id'].presence || conversation.last_incoming_message.source_id
  end

  def reply_edge
    conversation.additional_attributes['type'] == PublicCommentConversation::INSTAGRAM_COMMENT ? 'replies' : 'comments'
  end

  def fail_message(error)
    Messages::StatusUpdateService.new(message, 'failed', error).perform
  end
end
