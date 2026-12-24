import { buildFacebookLoginScopes } from '../facebookScopes';

describe('buildFacebookLoginScopes', () => {
  it('leaves out the comment permissions unless they are asked for', () => {
    const scopes = buildFacebookLoginScopes({ includeInstagramScopes: true });

    expect(scopes).toContain('instagram_manage_messages');
    expect(scopes).not.toContain('instagram_manage_comments');
    expect(scopes).not.toContain('pages_manage_engagement');
  });

  it('asks for the Instagram comment permission only with Instagram', () => {
    const pageOnly = buildFacebookLoginScopes({ includeCommentScopes: true });
    const withInstagram = buildFacebookLoginScopes({
      includeCommentScopes: true,
      includeInstagramScopes: true,
    });

    expect(pageOnly).toContain('pages_read_user_content');
    expect(pageOnly).toContain('pages_manage_engagement');
    expect(pageOnly).not.toContain('instagram_manage_comments');
    expect(withInstagram).toContain('instagram_manage_comments');
  });
});
