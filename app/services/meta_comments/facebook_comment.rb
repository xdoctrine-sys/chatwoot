# https://developers.facebook.com/docs/graph-api/webhooks/reference/page/#feed
class MetaComments::FacebookComment
  CONVERSATION_TYPE = PublicCommentConversation::FACEBOOK_COMMENT

  pattr_initialize :page_id, :value

  def self.new_comment?(change)
    change['field'] == 'feed' && change.dig('value', 'item') == 'comment' && change.dig('value', 'verb') == 'add'
  end

  def channel
    @channel ||= Channel::FacebookPage.find_by(page_id: page_id)
  end

  def id
    value['comment_id']
  end

  def post_id
    value['post_id']
  end

  # Facebook sends the post id as the parent of a top level comment.
  def parent_comment_id
    value['parent_id'] unless value['parent_id'] == post_id
  end

  def sender_id
    value.dig('from', 'id')
  end

  def sender_name
    value.dig('from', 'name')
  end

  def content
    [value['message'], value['photo']].compact_blank.join("\n")
  end

  def from_business?
    sender_id == page_id
  end

  def permalink
    value.dig('post', 'permalink_url') || "https://www.facebook.com/#{post_id}"
  end
end
