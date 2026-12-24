<script setup>
import { computed } from 'vue';
import { useChannelName } from 'dashboard/composables/useChannelName';
import ChannelIcon from 'next/icon/ChannelIcon.vue';

const props = defineProps({
  channels: { type: Array, required: true },
  activeKey: { type: String, default: '' },
});

const emit = defineEmits(['change']);

const { getChannelName } = useChannelName();

const ACTIVE_CLASS = 'bg-n-blue-3 border-n-blue-7 text-n-blue-11';
const INACTIVE_CLASS =
  'border-n-weak text-n-slate-12 hover:bg-n-alpha-2 dark:hover:bg-n-alpha-3';

const tabs = computed(() =>
  props.channels.map(channel => ({
    ...channel,
    name: getChannelName(channel.inbox),
  }))
);

const onSelect = key => {
  if (key !== props.activeKey) emit('change', key);
};
</script>

<template>
  <div
    role="group"
    :aria-label="$t('CHAT_LIST.CHANNEL_FILTER_LABEL')"
    class="flex flex-shrink-0 items-center gap-1 px-3 pb-2 overflow-x-auto no-scrollbar"
  >
    <button
      type="button"
      class="flex items-center flex-shrink-0 px-1.5 text-xs border border-solid rounded-full h-7"
      :class="activeKey ? INACTIVE_CLASS : ACTIVE_CLASS"
      :aria-pressed="!activeKey"
      @click="onSelect('')"
    >
      {{ $t('CHAT_LIST.FILTER_ALL') }}
    </button>
    <button
      v-for="tab in tabs"
      :key="tab.key"
      type="button"
      :title="tab.inbox.name"
      class="flex items-center flex-shrink-0 gap-1 px-1.5 text-xs border border-solid rounded-full h-7"
      :class="tab.key === activeKey ? ACTIVE_CLASS : INACTIVE_CLASS"
      :aria-pressed="tab.key === activeKey"
      @click="onSelect(tab.key)"
    >
      <ChannelIcon :inbox="tab.inbox" use-brand-icon class="size-3.5" />
      <span class="truncate max-w-32">{{ tab.name }}</span>
    </button>
  </div>
</template>
