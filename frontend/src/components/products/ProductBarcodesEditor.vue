<template>
  <div>
    <div class="d-flex align-center ga-2">
      <v-text-field
        v-model="draft"
        :label="t('products.barcode')"
        :loading="loading"
        variant="outlined"
        hide-details
        @keydown.enter.prevent="add"
      >
        <template #append-inner>
          <v-btn
            icon="mdi-barcode-scan"
            variant="text"
            :aria-label="t('common.scanBarcode')"
            @click="scannerOpen = true"
          />
        </template>
      </v-text-field>
      <v-btn color="primary" variant="tonal" :disabled="!draft.trim()" @click="add">
        {{ t('common.add') }}
      </v-btn>
    </div>
    <div v-if="codes.length" class="d-flex flex-wrap ga-2 mt-3">
      <v-chip
        v-for="(code, index) in codes"
        :key="code"
        closable
        :color="index === 0 ? 'primary' : undefined"
        @click:close="remove(code)"
      >
        <v-icon v-if="index === 0" start size="14">mdi-star</v-icon>
        {{ code }}
      </v-chip>
    </div>
    <div v-if="codes.length > 1" class="text-caption text-medium-emphasis mt-1">
      {{ t('products.barcodePrimaryHint') }}
    </div>
    <BarcodeScannerDialog v-model="scannerOpen" @detected="onDetected" />
  </div>
</template>

<script setup lang="ts">
import { computed, ref } from 'vue'
import { useI18n } from 'vue-i18n'
import BarcodeScannerDialog from '@/components/common/BarcodeScannerDialog.vue'

const { t } = useI18n()

const props = withDefaults(defineProps<{
  modelValue: string[]
  loading?: boolean
}>(), { loading: false })

const emit = defineEmits<{
  'update:modelValue': [value: string[]]
  added: [value: string]
}>()

const draft = ref('')
const scannerOpen = ref(false)

const codes = computed(() => props.modelValue || [])

function add() {
  const code = draft.value.trim()
  if (!code) return
  if (props.modelValue.includes(code)) {
    draft.value = ''
    return
  }
  emit('update:modelValue', [...props.modelValue, code])
  emit('added', code)
  draft.value = ''
}

function remove(code: string) {
  emit('update:modelValue', props.modelValue.filter(item => item !== code))
}

function onDetected(code: string) {
  draft.value = String(code || '').trim()
  if (draft.value) add()
}
</script>
