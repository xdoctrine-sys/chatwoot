# Facebook and Instagram comments share an inbox with Messenger and Instagram direct messages.
# These conversations are public: everything sent in them is published under the post.
module PublicCommentConversation
  extend ActiveSupport::Concern

  FACEBOOK_COMMENT = 'facebook_comment'.freeze
  INSTAGRAM_COMMENT = 'instagram_comment'.freeze
  PUBLIC_COMMENT_TYPES = [FACEBOOK_COMMENT, INSTAGRAM_COMMENT].freeze

  included do
    scope :without_public_comments, lambda {
      type = additional_attribute_arel('type')
      where(type.eq(nil).or(type.not_in(PUBLIC_COMMENT_TYPES)))
    }
    scope :public_comments_on, ->(post_id) { where(additional_attribute_arel('comment_post_id').eq(post_id)) }
  end

  class_methods do
    def additional_attribute_arel(key)
      Arel::Nodes::InfixOperation.new('->>', arel_table[:additional_attributes], Arel::Nodes.build_quoted(key))
    end
  end

  def public_comment?
    PUBLIC_COMMENT_TYPES.include?(additional_attributes['type'])
  end
end
