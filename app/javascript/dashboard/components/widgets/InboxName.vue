<script setup>
import ChannelIcon from 'dashboard/components-next/icon/ChannelIcon.vue';
import { useChannelName } from 'dashboard/composables/useChannelName';

const props = defineProps({
  inbox: {
    type: Object,
    default: () => {},
  },
});

const { channelName, channelTextClass } = useChannelName(() => props.inbox);
</script>

<template>
  <div :title="inbox.name" class="flex items-center gap-1 min-w-0">
    <ChannelIcon
      :inbox="inbox"
      use-brand-icon
      class="size-3.5 flex-shrink-0 text-n-slate-11"
    />
    <span class="truncate text-label-small" :class="channelTextClass">
      {{ channelName }}
    </span>
  </div>
</template>
