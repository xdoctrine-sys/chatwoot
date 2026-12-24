# https://developers.facebook.com/docs/graph-api/webhooks/reference/instagram/#comments
class MetaComments::InstagramComment
  CONVERSATION_TYPE = PublicCommentConversation::INSTAGRAM_COMMENT

  pattr_initialize :instagram_id, :value

  def self.new_comment?(change)
    change['field'] == 'comments'
  end

  def channel
    @channel ||= Channel::FacebookPage.find_by(instagram_id: instagram_id)
  end

  # The field reference names it `id`, the Facebook Login examples name it `comment_id`.
  def id
    value['id'] || value['comment_id']
  end

  def post_id
    value.dig('media', 'id')
  end

  def parent_comment_id
    value['parent_id']
  end

  def sender_id
    value.dig('from', 'id')
  end

  def sender_name
    value.dig('from', 'username')
  end

  def content
    value['text'].to_s
  end

  def from_business?
    [instagram_id, value['self_ig_scoped_id']].include?(sender_id)
  end

  # The webhook has no link to the post. A comment without its link is still worth answering.
  def permalink
    response = MetaComments::GraphClient.new(channel).get(post_id, fields: 'permalink')
    response.parsed_response['permalink'] if response.success?
  rescue HTTParty::Error, SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError => e
    Rails.logger.warn("Could not load the link of Instagram post #{post_id}: #{e.message}")
    nil
  end
end
