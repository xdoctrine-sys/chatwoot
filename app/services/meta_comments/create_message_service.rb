# Stores a Facebook or Instagram comment. Each person gets one conversation per post.
class MetaComments::CreateMessageService
  pattr_initialize :comment

  delegate :channel, to: :comment
  delegate :inbox, to: :channel

  def perform
    return if channel.blank? || comment.sender_id.blank?
    return if inbox.messages.exists?(source_id: comment.id)
    return create_business_reply if comment.from_business?

    create_message(find_or_create_conversation, message_type: :incoming, sender: contact_inbox.contact)
  end

  private

  # A reply written on Facebook or Instagram itself. The page's other comments belong to no conversation.
  def create_business_reply
    parent = inbox.messages.find_by(source_id: comment.parent_comment_id) if comment.parent_comment_id.present?
    return if parent.blank?

    create_message(parent.conversation, message_type: :outgoing, status: :delivered, external_echo: true)
  end

  def create_message(conversation, external_echo: nil, **attributes)
    conversation.messages.create!(
      account_id: conversation.account_id,
      inbox_id: conversation.inbox_id,
      source_id: comment.id,
      content: comment.content.presence || I18n.t('conversations.messages.comment_without_text'),
      content_attributes: { in_reply_to_external_id: comment.parent_comment_id, external_echo: external_echo }.compact,
      **attributes
    )
  end

  def find_or_create_conversation
    contact_inbox.conversations.public_comments_on(comment.post_id).last || create_conversation
  end

  def create_conversation
    Conversation.create!(
      account_id: inbox.account_id,
      inbox_id: inbox.id,
      contact_id: contact_inbox.contact_id,
      contact_inbox_id: contact_inbox.id,
      additional_attributes: {
        type: comment.class::CONVERSATION_TYPE,
        comment_post_id: comment.post_id,
        referer: comment.permalink
      }.compact
    )
  end

  def contact_inbox
    @contact_inbox ||= ContactInboxWithContactBuilder.new(
      source_id: comment.sender_id,
      inbox: inbox,
      contact_attributes: { name: comment.sender_name }
    ).perform
  end
end
