import Settings from '../Settings.vue';

const computeWhatsappUnauthorized = context =>
  Settings.computed.whatsappUnauthorized.call(context);

describe('Inbox Settings', () => {
  it('shows WhatsApp reauthorization for embedded signup inboxes without checking account feature flags', () => {
    const isFeatureEnabledonAccount = vi.fn(() => false);

    const result = computeWhatsappUnauthorized({
      accountId: 1,
      isAWhatsAppCloudChannel: true,
      isEmbeddedSignupWhatsApp: true,
      isFeatureEnabledonAccount,
      isOnChatwootCloud: true,
      inbox: {
        reauthorization_required: true,
      },
    });

    expect(result).toBe(true);
    expect(isFeatureEnabledonAccount).not.toHaveBeenCalled();
  });

  it('does not show WhatsApp reauthorization for manual WhatsApp inboxes', () => {
    const result = computeWhatsappUnauthorized({
      isAWhatsAppCloudChannel: true,
      isEmbeddedSignupWhatsApp: false,
      inbox: {
        reauthorization_required: true,
      },
    });

    expect(result).toBe(false);
  });

  describe('Facebook comments connection', () => {
    const computeCommentsConnect = overrides =>
      Settings.computed.facebookCommentsConnectAvailable.call({
        isAFacebookInbox: true,
        currentRole: 'administrator',
        inbox: { reauthorization_required: false },
        globalConfig: { enableMetaComments: true },
        ...overrides,
      });

    it('is offered to administrators of a connected page inbox', () => {
      expect(computeCommentsConnect()).toBe(true);
    });

    it.each([
      [
        'comments are disabled',
        { globalConfig: { enableMetaComments: false } },
      ],
      ['the user is an agent', { currentRole: 'agent' }],
      ['the inbox is not a Facebook page', { isAFacebookInbox: false }],
      [
        'the disconnected banner is already shown',
        { inbox: { reauthorization_required: true } },
      ],
    ])('is hidden when %s', (_, overrides) => {
      expect(computeCommentsConnect(overrides)).toBe(false);
    });
  });
});
