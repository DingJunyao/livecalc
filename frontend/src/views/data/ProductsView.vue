<template>
  <!-- 顶部导航栏 - 移到 container 外面以便固定 -->
  <v-app-bar elevation="0" color="background" density="comfortable" fixed>
    <v-app-bar-nav-icon @click="toggleSidebar(isDesktop)" />
    <v-app-bar-title class="text-h6">{{ t('products.title') }}</v-app-bar-title>
    <template #append>
      <CalcContextMenu />
      <v-btn
        v-if="lgAndUp"
        variant="text"
        prepend-icon="mdi-package-variant-closed"
        @click="showSpecGroupsDialog = true"
      >
        {{ t('products.specGroupManage') }}
      </v-btn>
      <v-btn
        v-else
        icon="mdi-package-variant-closed"
        variant="text"
        :aria-label="t('products.specGroupManage')"
        :title="t('products.specGroupManage')"
        @click="showSpecGroupsDialog = true"
      />
      <v-btn icon="mdi-refresh" variant="text" :loading="loading" @click="loadProducts" />
    </template>
  </v-app-bar>

  <v-container fluid class="list-grid-container">
    <div class="d-flex ga-2 mb-4 align-center">
      <v-text-field
        v-model="search"
        :label="t('products.search')"
        prepend-inner-icon="mdi-magnify"
        variant="outlined"
        density="compact"
        hide-details
        clearable
        class="flex-grow-1"
        @update:model-value="debouncedSearch"
      />
      <FilterBar
        :filters="productFilters"
        :mobile="mdAndDown"
        @change="onFilterChange"
      />
      <v-switch
        v-model="aggregateByGroup"
        color="primary"
        :label="t('products.aggregateByGroup')"
        density="compact"
        hide-details
        class="flex-grow-0"
      />
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="text-center py-8">
      <v-progress-circular indeterminate color="primary" size="64" />
      <div class="text-body-1 mt-4">{{ t('products.loading') }}</div>
    </div>

    <!-- 错误提示 -->
    <v-alert v-else-if="error" type="error" class="mb-4">
      {{ error }}
      <template #append>
        <v-btn variant="text" @click="loadProducts">{{ t('products.retry') }}</v-btn>
      </template>
    </v-alert>

    <!-- 商品列表 -->
    <template v-else>
      <!-- 移动端：列表样式 -->
      <!-- 按规格组聚合视图（分析用；仅对当前页数据分组，组行展开显示页内成员） -->
      <v-card v-if="aggregateByGroup" elevation="0">
        <v-list lines="two">
          <template v-for="row in displayRows" :key="row.key">
            <template v-if="row.type === 'group'">
              <v-list-item @click="toggleGroup(row.id)">
                <template #prepend>
                  <v-avatar color="tertiary" size="40">
                    <v-icon icon="mdi-package-variant-closed" />
                  </v-avatar>
                </template>
                <v-list-item-title>{{ row.name }}</v-list-item-title>
                <v-list-item-subtitle>
                  {{ t('products.groupVariantsCount', { count: row.members.length }) }}
                </v-list-item-subtitle>
                <template #append>
                  <v-icon :icon="expandedGroups.has(row.id) ? 'mdi-chevron-up' : 'mdi-chevron-down'" size="small" />
                </template>
              </v-list-item>
              <template v-if="expandedGroups.has(row.id)">
                <v-list-item
                  v-for="member in row.members"
                  :key="member.id"
                  :to="`/data/products/${member.id}`"
                >
                  <template #prepend>
                    <v-avatar color="primary" size="32">
                      <span class="text-white">{{ member.name?.charAt(0) }}</span>
                    </v-avatar>
                  </template>
                  <v-list-item-title>{{ pendingName(member) }}</v-list-item-title>
                  <v-list-item-subtitle>
                    <span v-if="member.latest_price != null" class="text-tertiary font-weight-bold">
                      {{ formatMoney(member.latest_price, userCurrency) }}<span v-if="member.latest_price_unit" class="text-caption font-weight-regular text-medium-emphasis"> / {{ member.latest_price_unit }}</span>
                    </span>
                  </v-list-item-subtitle>
                  <template #append>
                    <FavoriteButton :active="favoriteIds.has(member.id)" @toggle="onToggleFavorite(member.id)" />
                    <v-btn icon="mdi-tag-plus" size="small" variant="text" @click.prevent="openPriceDialog(member)" />
                  </template>
                </v-list-item>
              </template>
            </template>
            <v-list-item v-else :to="`/data/products/${row.item.id}`">
              <template #prepend>
                <v-avatar color="primary" size="40">
                  <span class="text-white">{{ row.item.name?.charAt(0) }}</span>
                </v-avatar>
              </template>
              <v-list-item-title>{{ pendingName(row.item) }}</v-list-item-title>
              <v-list-item-subtitle>
                <span v-if="row.item.latest_price != null" class="text-tertiary font-weight-bold">
                  {{ formatMoney(row.item.latest_price, userCurrency) }}<span v-if="row.item.latest_price_unit" class="text-caption font-weight-regular text-medium-emphasis"> / {{ row.item.latest_price_unit }}</span>
                </span>
              </v-list-item-subtitle>
              <template #append>
                <FavoriteButton :active="favoriteIds.has(row.item.id)" @toggle="onToggleFavorite(row.item.id)" />
                <v-btn icon="mdi-tag-plus" size="small" variant="text" @click.prevent="openPriceDialog(row.item)" />
              </template>
            </v-list-item>
          </template>
          <v-list-item v-if="items.length === 0">
            <v-list-item-title class="text-center text-medium-emphasis">{{ t('products.empty') }}</v-list-item-title>
          </v-list-item>
        </v-list>
      </v-card>

      <v-card v-else-if="smAndDown" elevation="0">
        <v-list lines="two">
          <v-list-item
            v-for="item in items"
            :key="item.id"
            :to="`/data/products/${item.id}`"
          >
            <template #prepend>
              <v-avatar color="primary" size="40">
                <span class="text-white">{{ item.name?.charAt(0) }}</span>
              </v-avatar>
            </template>

            <v-list-item-title>
              {{ pendingName(item) }}
              <v-chip v-if="hasPending('product', item.id)" size="x-small" color="info" variant="tonal" class="ms-1">{{ t('products.pendingEdit') }}</v-chip>
            </v-list-item-title>
            <v-list-item-subtitle>
              <template v-if="pendingAliases(item)?.length">
                <v-chip
                  v-for="alias in pendingAliases(item)"
                  :key="alias"
                  size="x-small"
                  variant="tonal"
                  class="me-1"
                >{{ alias }}</v-chip>
                <br>
              </template>
              <span v-if="item.spec_group_name">{{ item.spec_group_name }}</span>
              <span v-if="item.latest_price != null" class="text-tertiary font-weight-bold ms-2">
                {{ formatMoney(item.latest_price, userCurrency) }}<span v-if="item.latest_price_unit" class="text-caption font-weight-regular text-medium-emphasis"> / {{ item.latest_price_unit }}</span>
              </span>
            </v-list-item-subtitle>

            <template #append>
              <div
                v-if="item.sparkline_data"
                style="width: 64px; height: 36px; position: relative; flex-shrink: 0; margin-inline-end: 4px"
              >
                <SparklineBackground :data="item.sparkline_data" color="primary" height="36" />
              </div>
              <FavoriteButton :active="favoriteIds.has(item.id)" @toggle="onToggleFavorite(item.id)" />
              <v-btn icon="mdi-tag-plus" size="small" variant="text" @click.prevent="openPriceDialog(item)" />
              <v-btn :icon="localeStore.isRtl ? 'mdi-chevron-left' : 'mdi-chevron-right'" size="small" variant="text" />
            </template>
          </v-list-item>

          <v-list-item v-if="items.length === 0">
            <v-list-item-title class="text-center text-medium-emphasis">
              {{ t('products.empty') }}
            </v-list-item-title>
          </v-list-item>
        </v-list>
      </v-card>

      <!-- 桌面端：卡片网格 -->
      <v-row v-else>
        <v-col
          v-for="item in items"
          :key="item.id"
          cols="12"
          sm="6"
          md="4"
          lg="3"
          xl="2"
        >
          <v-card
            elevation="0"
            class="list-grid-card"
            :to="`/data/products/${item.id}`"
            hover
          >
            <SparklineBackground
              v-if="item.sparkline_data"
              :data="item.sparkline_data"
              color="primary"
            />
            <v-card-text style="position: relative; z-index: 1">
              <div class="d-flex align-center mb-2">
                <v-avatar color="primary" size="40" class="me-3">
                  <span class="text-white">{{ item.name?.charAt(0) }}</span>
                </v-avatar>
                <div class="text-body-2 font-weight-medium text-truncate">
                  {{ pendingName(item) }}
                  <v-chip v-if="hasPending('product', item.id)" size="x-small" color="info" variant="tonal" class="ms-1">{{ t('products.pendingEdit') }}</v-chip>
                </div>
              </div>
              <div v-if="pendingAliases(item)?.length" class="text-caption mb-1">
                <v-chip
                  v-for="alias in pendingAliases(item)"
                  :key="alias"
                  size="x-small"
                  variant="tonal"
                  class="me-1"
                >{{ alias }}</v-chip>
              </div>
              <div v-if="item.spec_group_name" class="text-caption text-medium-emphasis">{{ item.spec_group_name }}</div>
              <div v-if="item.latest_price != null" class="text-subtitle-1 font-weight-bold text-tertiary">
                {{ formatMoney(item.latest_price, userCurrency) }}<span v-if="item.latest_price_unit" class="text-caption font-weight-regular text-medium-emphasis"> / {{ item.latest_price_unit }}</span>
              </div>
            </v-card-text>
            <v-divider />
            <v-card-actions style="position: relative; z-index: 1">
              <v-spacer />
              <FavoriteButton :active="favoriteIds.has(item.id)" @toggle="onToggleFavorite(item.id)" />
              <v-btn icon="mdi-tag-plus" size="small" variant="text" @click.prevent="openPriceDialog(item)" />
            </v-card-actions>
          </v-card>
        </v-col>

        <v-col v-if="items.length === 0" cols="12">
          <div class="text-center py-8 text-medium-emphasis">{{ t('products.empty') }}</div>
        </v-col>
      </v-row>
    </template>

    <!-- 分页器 -->
    <div v-if="total > 0" class="d-flex flex-wrap justify-center align-center ga-2 pa-4">
      <v-pagination
        :model-value="currentPage"
        :length="totalPages"
        :total-visible="totalVisible"
        rounded="circle"
        density="comfortable"
        @update:model-value="onPageChange"
      />
      <div class="d-flex align-center ga-2">
        <v-select
          v-model="pageSize"
          :items="[10, 20, 50, 100]"
          :label="t('products.perPage')"
          variant="outlined"
          density="compact"
          hide-details
          style="max-width: 90px"
          @update:model-value="handlePageSizeChange"
        />
        <span class="text-caption text-medium-emphasis">{{ t('products.totalCount', { count: total }) }}</span>
      </div>
    </div>

    <!-- FAB 浮动添加按钮 -->
    <v-btn
      icon="mdi-plus"
      color="primary"
      size="large"
      elevation="8"
      class="position-fixed"
      style="bottom: 80px; inset-inline-end: 24px"
      @click="showAddDialog = true"
    />

    <SpecGroupsDialog v-model="showSpecGroupsDialog" />

    <!-- 快速记录价格对话框 -->
    <QuickPriceRecordDialog
      v-model="showPriceDialog"
      :product-id="priceDialogProduct?.id ?? null"
      :product-name="priceDialogProduct?.name ?? ''"
      @saved="onPriceSaved"
    />

    <!-- 添加对话框 -->
    <v-dialog v-model="showAddDialog" max-width="500">
      <v-card>
        <v-card-title class="d-flex align-center pa-4">
          <span class="text-h6">{{ t('products.addTitle') }}</span>
          <v-spacer />
          <v-btn icon="mdi-close" variant="text" size="small" :aria-label="t('common.close')" @click="showAddDialog = false" />
        </v-card-title>
        <v-card-text>
          <v-form>
            <v-text-field
              v-model="form.name"
              :label="t('products.nameRequired')"
              variant="outlined"
              required
              class="mb-2"
            />
            <!-- 规格预览：名称里检测到净含量/包装量时一键采用；也可手动维护。
                 记价表单的默认数量优先按这里存的规格预填（无规格时按 1 个记价偏好单位折算） -->
            <div v-if="specSuggestions.length > 0" class="mb-2">
              <v-chip
                v-for="s in specSuggestions"
                :key="`${s.amount} ${s.unit}`"
                size="small"
                color="primary"
                variant="tonal"
                class="mr-2"
                @click="adoptSpec(s)"
              >
                {{ t('products.specAdopt', { amount: s.amount, unit: s.unit }) }}
              </v-chip>
            </div>
            <div class="d-flex ga-2 mb-1">
              <v-autocomplete
                v-model="specPackageUnitId"
                :items="packUnitOptions"
                item-title="title"
                item-value="id"
                :label="t('products.specPackageUnit')"
                :no-data-text="t('products.inputKeyword')"
                variant="outlined"
                clearable
              />
              <v-text-field
                v-model.number="form.spec_amount"
                :label="t('products.specAmount')"
                type="number"
                min="0"
                step="any"
                variant="outlined"
                clearable
                style="max-width: 28%"
              />
              <v-autocomplete
                v-model="form.spec_unit_id"
                :items="specUnitOptions"
                item-title="title"
                item-value="id"
                :label="t('products.specUnit')"
                :no-data-text="t('products.inputKeyword')"
                variant="outlined"
                clearable
              />
            </div>
            <div class="text-caption text-medium-emphasis mb-4">{{ t('products.specHint') }}</div>
            <v-autocomplete
              v-if="!createNewIngredient"
              v-model="selectedIngredient"
              v-model:search="ingredientSearch"
              :items="ingredients"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('products.linkedIngredientRequired')"
              variant="outlined"
              required
              :loading="loadingIngredients"
              :no-data-text="ingredientSearch ? t('products.noMatchingIngredient') : t('products.inputKeyword')"
              :placeholder="t('products.searchIngredientPlaceholder')"
              clearable
              return-object
              auto-select-first
              hide-selected
              :custom-filter="() => true"
              class="mb-4"
            >
              <template #item="{ props, item }">
                <v-list-item v-bind="props">
                  <v-list-item-subtitle v-if="item.raw.aliases && item.raw.aliases.length > 0">
                    {{ t('products.aliases') }}: {{ item.raw.aliases.join(', ') }}
                  </v-list-item-subtitle>
                </v-list-item>
              </template>
            </v-autocomplete>
            <v-switch
              v-model="createNewIngredient"
              color="primary"
              :label="t('products.newSameIngredient')"
              hide-details
              class="mb-2"
              :hint="t('products.newSameIngredientHint')"
              persistent-hint
            />
            <!-- 勾选「新增对应原料」后，在这里填写要新建的原料（名称留空则与商品同名） -->
            <v-expand-transition>
              <div v-if="createNewIngredient" class="mt-4 mb-4">
                <v-text-field
                  v-model="newIngredient.name"
                  :label="t('ingredients.ingredientName')"
                  :placeholder="form.name.trim()"
                  :hint="t('products.newIngredientNameHint')"
                  persistent-hint
                  variant="outlined"
                  class="mb-4"
                />
                <v-select
                  v-model="newIngredient.category_id"
                  :items="categoryOptions"
                  item-title="title"
                  item-value="value"
                  :label="t('ingredients.category')"
                  variant="outlined"
                  clearable
                  :placeholder="t('ingredients.categoryPlaceholder')"
                  class="mb-4"
                />
                <v-combobox
                  v-model="newIngredient.aliases"
                  :label="t('ingredients.aliases')"
                  variant="outlined"
                  multiple
                  chips
                  closable-chips
                  hide-selected
                  :placeholder="t('ingredients.aliasesPlaceholder')"
                  :no-data-text="t('ingredients.aliasesNoData')"
                  :delimiters="[',', '，', ' ']"
                />
              </div>
            </v-expand-transition>
            <ProductBarcodesEditor
              v-model="form.barcodes"
              :loading="barcodeLookupLoading"
              class="mb-4"
              @added="handleBarcode"
            />
            <v-select
              v-model="form.spec_group_id"
              :items="specGroupOptions"
              item-title="name"
              item-value="id"
              :label="t('products.specGroup')"
              :no-data-text="t('products.specGroupNoData')"
              :hint="t('products.specGroupHint')"
              persistent-hint
              variant="outlined"
              clearable
              class="mb-4"
            />
            <v-text-field
              v-if="!form.spec_group_id"
              v-model="form.spec_group_name"
              :label="t('products.specGroupNew')"
              :hint="t('products.specGroupNewHint')"
              persistent-hint
              variant="outlined"
              class="mb-4"
            />
            <v-combobox
              v-model="form.aliases"
              :label="t('products.aliases')"
              variant="outlined"
              multiple
              chips
              closable-chips
              :hint="t('products.aliasesHint')"
              persistent-hint
            />
            <!-- 自定义单位 / 营养信息：在新增商品时先填好，保存商品时一并保存 -->
            <div class="d-flex flex-wrap ga-2 mt-4">
              <v-btn
                variant="tonal"
                color="primary"
                prepend-icon="mdi-ruler"
                @click="showDraftUnitsDialog = true"
              >
                {{ draftUnits.length > 0
                  ? t('products.draftUnitsButtonCount', { count: draftUnits.length })
                  : t('products.draftUnitsButton') }}
              </v-btn>
              <v-btn
                variant="tonal"
                color="success"
                prepend-icon="mdi-food-apple-outline"
                @click="showDraftNutritionDialog = true"
              >
                {{ draftNutrientCount > 0
                  ? t('products.draftNutritionButtonCount', { count: draftNutrientCount })
                  : t('products.draftNutritionButton') }}
              </v-btn>
            </div>
            <div class="text-caption text-medium-emphasis mt-2">
              {{ t('products.draftSavedTogether', { target: t('common.entityProduct') }) }}
            </div>
            <SimilarProductsPanel
              :name="form.name"
              :ingredient-id="form.ingredient_id"
              :barcode="form.barcodes[0] || ''"
              class="mt-4"
              @action="onSimilarAction"
            />
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn @click="showAddDialog = false">{{ t('prices.cancel') }}</v-btn>
          <v-btn color="primary" :loading="saving" @click="saveItem">{{ t('prices.save') }}</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 相似商品还没有规格组：先填规格组名称（默认用它自己的名字，可改）再建组 -->
    <v-dialog v-model="specGroupNameDialog" max-width="420">
      <v-card>
        <v-card-title class="pa-4">{{ t('products.specGroupCreate') }}</v-card-title>
        <v-card-text>
          <div class="text-body-2 text-medium-emphasis mb-3">
            {{ t('products.specGroupCreateForHint', { name: specGroupNameProduct?.name || '' }) }}
          </div>
          <v-text-field
            v-model="specGroupName"
            :label="t('products.specGroupName')"
            :error-messages="specGroupNameError"
            variant="outlined"
            @keyup.enter="createSpecGroupFromSimilar"
            @update:model-value="specGroupNameError = ''"
          />
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn @click="specGroupNameDialog = false">{{ t('common.cancel') }}</v-btn>
          <v-btn
            color="primary"
            :loading="creatingSpecGroup"
            :disabled="!specGroupName.trim()"
            @click="createSpecGroupFromSimilar"
          >
            {{ t('common.confirm') }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 新增商品时的自定义单位 / 营养信息草稿编辑（保存商品时才落库） -->
    <ProductDraftUnitsDialog
      v-model="showDraftUnitsDialog"
      v-model:units="draftUnits"
      :ingredient-id="form.ingredient_id"
      :target="t('common.entityProduct')"
    />
    <ProductDraftNutritionDialog
      v-model="showDraftNutritionDialog"
      v-model:nutrients="draftNutrients"
      v-model:amount="draftNutritionBasis.amount"
      v-model:unit="draftNutritionBasis.unit"
      :ingredient-id="form.ingredient_id"
      :target="t('common.entityProduct')"
      @scan="applyDraftNutritionScan"
    />
  </v-container>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import CalcContextMenu from '@/components/layout/CalcContextMenu.vue'
import { useRoute, useRouter } from 'vue-router'
import { useDisplay } from 'vuetify'
import { api } from '@/api'
import { getErrorMessage } from '@/utils/errorHandler'
import { useMobileDrawerControl } from '@/composables/useMobileDrawer'
import QuickPriceRecordDialog from '@/components/prices/QuickPriceRecordDialog.vue'
import FilterBar from '@/components/common/FilterBar.vue'
import ProductBarcodesEditor from '@/components/products/ProductBarcodesEditor.vue'
import SimilarProductsPanel from '@/components/products/SimilarProductsPanel.vue'
import SpecGroupsDialog from '@/components/products/SpecGroupsDialog.vue'
import type { FilterConfig } from '@/components/common/FilterBar.vue'
import { useLatestPrices, formatUnitPrice } from '@/composables/useLatestPrices'
import { useUserCurrency } from '@/composables/useUserCurrency'
import { useLocaleStore } from '@/stores/locale'
import { formatMoney } from '@/utils/currency'
import SparklineBackground from '@/components/charts/SparklineBackground.vue'
import { useGlobalSnackbar } from '@/composables/useGlobalSnackbar'
import { usePendingProposals } from '@/composables/usePendingProposals'
import { lookupBarcode } from '@/utils/barcodeLookup'
import ProductDraftUnitsDialog from '@/components/entities/EntityDraftUnitsDialog.vue'
import ProductDraftNutritionDialog from '@/components/entities/EntityDraftNutritionDialog.vue'
import type { NutritionLabelScanResult } from '@/utils/nutritionLabelScan'
import { buildDraftNotices, persistEntityDrafts } from '@/utils/entityDrafts'
import { reconcileUnitsAfterIngredientChange, nextDraftUnitId } from '@/utils/entityDraftPlan'
import { sortPackUnitOptions } from '@/utils/unitOptions'
import type { EntityDraftNutrient, EntityDraftUnit } from '@/utils/entityDraftPlan'
import { DEFAULT_NUTRITION_BASIS } from '@/utils/nutritionBasis'
import { parseSpecs, type ParsedSpec } from '@/utils/specParser'
import { useFavorites } from '@/composables/useFavorites'
import FavoriteButton from '@/components/common/FavoriteButton.vue'

const { t } = useI18n()
const { notify } = useGlobalSnackbar()

const route = useRoute()
const localeStore = useLocaleStore()
const { currency: userCurrency } = useUserCurrency()
const router = useRouter()
const { isDesktop, toggleSidebar } = useMobileDrawerControl()
const { smAndDown, mdAndDown, md, lgAndUp } = useDisplay()

interface Product {
  id: number
  name: string
  barcode?: string
  barcodes?: string[]
  spec_group_id?: number | null
  spec_group_name?: string | null
  aliases?: string[]
  description?: string
  created_at?: string
}

interface Ingredient {
  id: number
  name: string
  aliases?: string[]
  default_unit?: string
}

const items = ref<Product[]>([])

// 待审提议标记
const { load: loadPendingProposals, has: hasPending, getPayload: getPendingPayload } = usePendingProposals()

// 待审草稿覆盖：普通用户提交后，列表显示提议中的新值（name/aliases）
const pendingName = (item: Product) => {
  const p = getPendingPayload('product', item.id)
  return p?.name ?? item.name
}
const pendingAliases = (item: Product) => {
  const p = getPendingPayload('product', item.id)
  if (Array.isArray(p?.aliases)) return p.aliases
  return item.aliases || []
}

// 当天平均单价
const { load: loadLatestPrices } = useLatestPrices(
  items,
  (item) => `/products/entity/${item.id}/latest-price`
)
const loading = ref(true)
const error = ref<string | null>(null)
const search = ref((route.query.search as string) || '')
const showAddDialog = ref(false)
const showSpecGroupsDialog = ref(false)
const saving = ref(false)
const barcodeLookupLoading = ref(false)
const createNewIngredient = ref(false)
const returnTo = ref('')

// 快速记录价格相关
const showPriceDialog = ref(false)
const priceDialogProduct = ref<Product | null>(null)

// 原料列表
const ingredients = ref<Ingredient[]>([])
const loadingIngredients = ref(false)
const ingredientSearch = ref('')
const selectedIngredient = ref<Ingredient | null>(null)

const form = ref({
  name: '',
  barcodes: [] as string[],
  aliases: [] as string[],
  ingredient_id: null as number | null,
  spec_group_id: null as number | null,
  spec_group_name: '',
  spec_amount: null as number | null,
  spec_unit_id: null as number | null,
})

// 规格（净含量/包装量）：数量+标准单位落 products.spec_*；包装单位（袋/包/盒…）
// 不是商品表字段——三元组齐时作为一行自定义单位草稿（is_default）随保存落库，
// 记价默认单位联动（自动切「袋」）与换算链随之生效。散装商品三项留空即可保存。
const specUnitOptions = ref<Array<{ id: number; title: string; name: string; abbr: string }>>([])
const packUnitOptions = ref<Array<{ id: number; title: string; name: string; abbr: string }>>([])
const specPackageUnitId = ref<number | null>(null)
async function loadSpecUnitOptions() {
  try {
    const res = await api.get('/units/', { params: { limit: 500 } })
    const rows: any[] = res?.items || res || []
    const toOption = (u: any) => ({ id: u.id, title: u.name, name: u.name, abbr: u.abbreviation })
    specUnitOptions.value = rows
      .filter((u: any) => u?.is_active !== false && ['mass', 'volume'].includes(u?.unit_type))
      .map(toOption)
    packUnitOptions.value = sortPackUnitOptions(
      rows
        .filter((u: any) => u?.is_active !== false && u?.unit_type === 'count')
        .map(toOption),
    )
  } catch {
    specUnitOptions.value = []
    packUnitOptions.value = []
  }
}

/** 单位行匹配：解析器的标准名（kg/g/mL/L/斤…）对 name 或 abbreviation 都要能命中
 *  （units 表 name 是「千克/克/升/毫升」，abbreviation 才是 kg/g/L/mL）。 */
function findSpecUnit<T extends { name: string; abbr: string }>(options: T[], canonical: string): T | undefined {
  return options.find(u => u.name === canonical || u.abbr === canonical)
}

// 名称里检测到的规格建议（尚未填规格时展示；主规格在名称尾部，排最前，最多 3 个）
const specSuggestions = computed<ParsedSpec[]>(() => {
  if (form.value.spec_amount && form.value.spec_amount > 0) return []
  return parseSpecs(form.value.name).slice(-3).reverse()
})

function adoptSpec(s: ParsedSpec) {
  // 只填「数量 + 标准单位」；包装单位由人在下拉里选（名称里一般不会写「一袋」）
  form.value.spec_amount = s.amount
  const row = findSpecUnit(specUnitOptions.value, s.unit)
  if (row) form.value.spec_unit_id = row.id
}

/** 规格三元组（包装单位 = 数量 × 标准单位）→ 单位草稿一行（同名覆盖，is_default）。
 *  保存商品时随 persistEntityDrafts 落库：记价默认单位自动切「袋」，换算链即生效。 */
function upsertSpecDraftFromForm() {
  const packRow = packUnitOptions.value.find(u => u.id === specPackageUnitId.value)
  const stdRow = specUnitOptions.value.find(u => u.id === form.value.spec_unit_id)
  const amount = form.value.spec_amount
  if (!packRow || !stdRow || !amount || amount <= 0) return
  const existing = draftUnits.value.find(u => u.unit_name === packRow.name)
  if (existing) {
    existing.weight_per_unit = Number(amount)
    existing.weight_unit_id = stdRow.id
    existing.weight_unit_override_id = null
    existing.is_default = true
  } else {
    draftUnits.value.push({
      id: nextDraftUnitId(draftUnits.value),
      unit_name: packRow.name,
      weight_per_unit: Number(amount),
      is_default: true,
      weight_unit_id: stdRow.id,
      weight_unit_override_id: null,
    })
  }
}

// ==================== 按规格组聚合视图 ====================
// 默认平铺；开启后仅对**当前页**数据按 spec_group_id 分组（组可能跨页，
// 组行显示的是本页命中的档位），组行点击展开/收起成员。
const aggregateByGroup = ref(false)
const expandedGroups = ref<Set<number>>(new Set())
type AggregateRow =
  | { key: string; type: 'single'; item: Product }
  | { key: string; type: 'group'; id: number; name: string; members: Product[] }
const displayRows = computed<AggregateRow[]>(() => {
  const rows: AggregateRow[] = []
  const byId = new Map<number, Extract<AggregateRow, { type: 'group' }>>()
  for (const item of items.value) {
    if (item.spec_group_id && item.spec_group_name) {
      let g = byId.get(item.spec_group_id)
      if (!g) {
        g = { key: `g-${item.spec_group_id}`, type: 'group', id: item.spec_group_id, name: item.spec_group_name, members: [] }
        byId.set(item.spec_group_id, g)
        rows.push(g)
      }
      g.members.push(item)
    } else {
      rows.push({ key: `s-${item.id}`, type: 'single', item })
    }
  }
  return rows
})
function toggleGroup(id: number) {
  const next = new Set(expandedGroups.value)
  if (next.has(id)) next.delete(id)
  else next.add(id)
  expandedGroups.value = next
}

// 当前原料下的规格组
const specGroupOptions = ref<{ id: number; name: string }[]>([])
async function loadSpecGroups() {
  if (!form.value.ingredient_id) {
    specGroupOptions.value = []
    return
  }
  try {
    const rows = await api.get('/product-spec-groups', {
      params: { ingredient_id: form.value.ingredient_id },
    })
    specGroupOptions.value = (rows || []).map((row: any) => ({ id: row.id, name: row.name }))
  } catch {
    specGroupOptions.value = []
  }
}
watch(() => form.value.ingredient_id, async () => {
  // 从相似商品「加入规格组」后已选中的组：换到同一原料时保留
  const keepGroupId = form.value.spec_group_id
  await loadSpecGroups()
  const keep = keepGroupId != null && specGroupOptions.value.some(o => o.id === keepGroupId)
  if (keep) {
    form.value.spec_group_id = keepGroupId
    return
  }
  form.value.spec_group_id = null
  form.value.spec_group_name = ''
})

// 「新增对应原料」要新建的原料：名称留空 / 与商品同名时按商品名称创建
const newIngredient = ref({
  name: '',
  category_id: null as number | null,
  aliases: [] as string[],
})

function resetNewIngredient() {
  newIngredient.value = { name: '', category_id: null, aliases: [] }
}

// 新增商品时的「自定义单位 / 营养信息」草稿：商品创建成功后才落库
const showDraftUnitsDialog = ref(false)
const showDraftNutritionDialog = ref(false)
const draftUnits = ref<EntityDraftUnit[]>([])
const draftNutrients = ref<EntityDraftNutrient[]>([])
// 草稿营养的基准（「每 X 单位」）：与营养素一起落库
const draftNutritionBasis = ref({ ...DEFAULT_NUTRITION_BASIS })
const draftNutrientCount = computed(() =>
  draftNutrients.value.filter(entry => entry.name.trim() && entry.value != null && Number(entry.value) > 0).length,
)

function resetDrafts() {
  showDraftUnitsDialog.value = false
  showDraftNutritionDialog.value = false
  draftUnits.value = []
  draftNutrients.value = []
  draftNutritionBasis.value = { ...DEFAULT_NUTRITION_BASIS }
}

/** 拍照识别带回的包装名称：名称栏还空着时预填（用户可改；填入后照常触发规格解析）。 */
function applyDraftNutritionScan(result: NutritionLabelScanResult) {
  if (!form.value.name.trim() && result.product_name) form.value.name = result.product_name
}

const queryValue = (key: string) => {
  const value = route.query[key]
  return Array.isArray(value) ? String(value[0] || '') : String(value || '')
}

function consumePrefill() {
  let storedPrefill: { barcode?: string; name?: string; brand?: string } | null = null
  try {
    storedPrefill = JSON.parse(sessionStorage.getItem('barcode-new-product') || 'null')
  } catch {
    storedPrefill = null
  }
  if (storedPrefill) sessionStorage.removeItem('barcode-new-product')

  const barcode = queryValue('barcode') || storedPrefill?.barcode || ''
  let name = queryValue('name') || storedPrefill?.name || ''
  const brand = queryValue('brand') || storedPrefill?.brand || ''
  const returnPath = queryValue('returnTo')
  if (!barcode && !name && !brand && !returnPath) return

  // 品牌字段已删除：外部/旧链接带来的品牌并进名称
  if (brand && !name.includes(brand)) name = `${brand} ${name}`.trim()
  form.value.barcodes = barcode ? [barcode] : []
  form.value.name = name
  if (barcode) handleBarcode(barcode)
  if (returnPath.startsWith('/') && !returnPath.startsWith('//')) {
    returnTo.value = returnPath
  }
  showAddDialog.value = true

  const query = { ...route.query }
  for (const key of ['barcode', 'name', 'brand', 'returnTo']) delete query[key]
  router.replace({ query })
}

async function handleBarcode(code: string) {
  const barcode = (code || '').trim()
  if (!barcode) return
  barcodeLookupLoading.value = true
  try {
    const result = await lookupBarcode(barcode)
    if (result.found) {
      if (!form.value.name.trim()) {
        const brand = (result.product.brand || '').trim()
        const name = (result.product.name || '').trim()
        form.value.name = brand && name && !name.includes(brand) ? `${brand} ${name}` : name
      }
      if (result.product.id) {
        notify(t('products.barcodeBelongsToExisting', { name: result.product.name }), 'info')
      } else {
        notify(t('products.barcodeFilled'), 'success')
      }
    } else if (!result.has_enabled_providers) {
      notify(t('products.noMatchingProductNoService'), 'info')
    } else {
      notify(result.errors[0] || t('products.noBarcodeProductInfo'), 'info')
    }
  } finally {
    barcodeLookupLoading.value = false
  }
}

// 选了相似商品里的已有商品：新增流程到此结束。来自记价页（returnTo）时把它带回去
// 回填价格表单，否则打开它的详情页。
function finishWithExistingProduct(product: any) {
  showAddDialog.value = false
  if (returnTo.value) {
    sessionStorage.setItem('barcode-price-return', JSON.stringify(product))
    router.push(returnTo.value)
    return
  }
  router.push(`/products/${product.id}`)
}

async function onSimilarAction(payload: { action: string; product: any }) {
  const { action, product } = payload
  if (action === 'use_existing') {
    finishWithExistingProduct(product)
    return
  }
  if (action === 'open' || action === 'merge') {
    showAddDialog.value = false
    router.push(`/products/${product.id}`)
    return
  }
  if (action === 'join_group') {
    if (product.spec_group_id) {
      form.value.spec_group_id = product.spec_group_id
      form.value.spec_group_name = ''
      return
    }
    openSpecGroupNameDialog(product)
    return
  }
  if (action === 'append_barcode') {
    // 同一个商品只是条码不同：把表单里的条码都追加给它，流程结束
    const codes = form.value.barcodes.map(item => String(item || '').trim()).filter(Boolean)
    if (!codes.length) return
    let appended = 0
    try {
      for (const code of codes) {
        await api.post(`/products/entity/${product.id}/barcodes`, {
          barcode: code,
          barcode_type: 'internal',
          is_primary: false,
        })
        appended++
      }
      notify(t('products.barcodeAppended', { name: product.name }), 'success')
      finishWithExistingProduct(product)
    } catch (e: any) {
      // 部分条码已追加成功：从表单移走，重试时只补剩下的
      if (appended > 0) {
        const done = codes.slice(0, appended)
        form.value.barcodes = form.value.barcodes.filter(item => !done.includes(String(item || '').trim()))
      }
      notify(getErrorMessage(e, t('products.saveProductFailed')), 'error')
    }
  }
}

// 相似商品还没有规格组：先填规格组名称（默认用它自己的名字，可改），
// 再把它作为初始成员建组，当前商品保存时再加入 → 两个商品同组
const specGroupNameDialog = ref(false)
const specGroupNameProduct = ref<any>(null)
const specGroupName = ref('')
const specGroupNameError = ref('')
const creatingSpecGroup = ref(false)

function openSpecGroupNameDialog(product: any) {
  specGroupNameProduct.value = product
  specGroupName.value = product.name || ''
  specGroupNameError.value = ''
  specGroupNameDialog.value = true
}

async function createSpecGroupFromSimilar() {
  const product = specGroupNameProduct.value
  const name = specGroupName.value.trim()
  if (!product || !name) return
  creatingSpecGroup.value = true
  try {
    const group = await api.post('/product-spec-groups', {
      name,
      ingredient_id: product.ingredient_id,
      initial_product_id: product.id,
    })
    form.value.spec_group_id = group.id
    form.value.spec_group_name = ''
    await loadSpecGroups()
    specGroupNameDialog.value = false
    notify(t('products.specGroupCreated'), 'success')
  } catch (e: any) {
    // 同原料下重名等：留在对话框里，名称可改后重试
    specGroupNameError.value = getErrorMessage(e, t('products.saveProductFailed'))
  } finally {
    creatingSpecGroup.value = false
  }
}

// 分页相关（从 URL 查询参数初始化）
const currentPage = ref(Number(route.query.page) || 1)
const pageSize = ref(Number(route.query.pageSize) || 20)
const total = ref(0)

const totalPages = computed(() => Math.ceil(total.value / pageSize.value))
const totalVisible = computed(() => lgAndUp.value ? 7 : md.value ? 5 : 3)

// 同步分页状态到 URL 查询参数
const syncToUrl = () => {
  router.replace({
    query: {
      ...route.query,
      page: String(currentPage.value),
      pageSize: String(pageSize.value),
      ...(search.value ? { search: search.value } : {}),
    }
  })
}

// 筛选器相关
const categoryOptions = ref<{ value: number; title: string }[]>([])
const requestFilters = ref<Record<string, any>>({})

const productFilters = computed<FilterConfig[]>(() => [
  {
    key: 'ingredient_ids',
    label: t('products.filterLinkedIngredient'),
    type: 'select',
    items: ingredients.value.map(i => ({ value: i.id, title: (i as any).display_name || i.name })),
    minWidth: '180px',
    maxWidth: '240px',
  },
  {
    key: 'ingredient_category_ids',
    label: t('products.filterIngredientCategory'),
    type: 'select',
    items: categoryOptions.value,
    minWidth: '160px',
    maxWidth: '220px',
  },
  {
    key: 'favorites_only',
    label: t('favorites.onlyFavorites'),
    type: 'toggle',
    minWidth: '140px',
  },
  {
    key: 'special_conditions',
    label: t('products.filterSpecialConditions'),
    type: 'multicheck',
    items: [
      { value: 'no_price', title: t('products.noPrice') },
      { value: 'no_recent_price', title: t('products.noRecentPrice') },
      { value: 'single_price', title: t('products.singlePrice') },
      { value: 'single_merchant', title: t('products.singleMerchant') },
    ],
    minWidth: '180px',
  },
])

const { ids: favoriteIds, load: loadFavorites, toggle: toggleFavoriteRaw } = useFavorites('product')
const favoritesOnly = computed(() => requestFilters.value.favorites_only === true)

const onToggleFavorite = async (id: number) => {
  const wasFav = favoriteIds.value.has(id)
  try {
    await toggleFavoriteRaw(id)
    notify(wasFav ? t('favorites.unfavorited') : t('favorites.favorited'), wasFav ? 'info' : 'success')
    if (favoritesOnly.value) loadProducts()
  } catch (e: any) {
    notify(getErrorMessage(e, wasFav ? t('favorites.unfavoriteFailed') : t('favorites.favoriteFailed')), 'error')
  }
}

const onFilterChange = (filterState: Record<string, any>) => {
  currentPage.value = 1
  requestFilters.value = filterState
  loadProducts()
}

const loadCategories = async () => {
  try {
    const response = await api.get('/ingredients/categories')
    categoryOptions.value = (response || []).map((c: any) => ({
      value: c.id,
      title: c.display_name || c.name,
    }))
  } catch (e: any) {
    console.error('Failed to load categories', e)
  }
}

// 加载原料列表
let ingredientOptionsSequence = 0
const loadIngredients = async (searchText?: string) => {
  const requestSequence = ++ingredientOptionsSequence
  loadingIngredients.value = true
  try {
    const params: Record<string, any> = { limit: 100 }
    if (searchText) {
      params.q = searchText
    }
    const response = await api.get('/ingredients', { params })
    if (requestSequence !== ingredientOptionsSequence) return
    ingredients.value = response.items || []
  } catch (e: any) {
    console.error('Failed to load ingredients', e)
  } finally {
    if (requestSequence === ingredientOptionsSequence) loadingIngredients.value = false
  }
}

// 监听原料搜索输入，防抖处理
let ingredientSearchTimeout: ReturnType<typeof setTimeout> | null = null
watch(ingredientSearch, (newVal) => {
  if (ingredientSearchTimeout) clearTimeout(ingredientSearchTimeout)
  ingredientSearchTimeout = setTimeout(() => {
    loadIngredients(newVal)
  }, 300)
})

/**
 * 换原料后调和草稿单位：引用在新原料里不存在时，先按名字改指向同名单位
 * （新原料同名优先，其次全局同名），实在没有才丢弃。
 * 读取失败不动数据（宁可留着悬空引用，也不误改用户刚填的草稿）。
 */
const reconcileDraftUnitsForIngredient = async (
  newIngredientId: number,
  previousIngredientId: number | null,
) => {
  if (!draftUnits.value.length) return
  const rowsOf = (data: any): any[] =>
    Array.isArray(data) ? data : (data?.items ?? [])
  let targetRows: any[] = []
  let globalRows: any[] = []
  const missingRefNames: Record<number, string> = {}
  try {
    const [targetResponse, globalsResponse] = await Promise.all([
      api.get(`/entities/ingredient/${newIngredientId}/units`),
      api.get('/units/', { params: { limit: 500 } }).catch(() => []),
    ])
    targetRows = rowsOf(targetResponse)
    globalRows = rowsOf(globalsResponse)
    if (previousIngredientId && previousIngredientId !== newIngredientId) {
      try {
        const previousResponse: any = await api.get(
          `/entities/ingredient/${previousIngredientId}/units`,
        )
        for (const row of rowsOf(previousResponse)) {
          missingRefNames[Number(row.id)] = String(row.unit_name ?? '').trim()
        }
      } catch {
        // 拿不到名字就只能移除（不猜）
      }
    }
  } catch {
    return
  }

  const reconcile = reconcileUnitsAfterIngredientChange({
    units: draftUnits.value.map(unit => ({
      id: unit.id,
      unit_name: unit.unit_name,
      weight_unit_id: unit.weight_unit_id ?? null,
      weight_unit_override_id: unit.weight_unit_override_id ?? null,
    })),
    targetIngredientUnits: targetRows.map(row => ({
      id: Number(row.id),
      unit_name: String(row.unit_name ?? ''),
    })),
    globalUnits: globalRows
      .filter(row => row && row.is_active !== false)
      .map(row => ({
        id: Number(row.id),
        unit_name: String(row.unit_name ?? row.name ?? '').trim(),
      })),
    missingRefNames,
  })
  if (reconcile.retargeted.length === 0 && reconcile.removed.length === 0) return

  const retargetById = new Map(reconcile.retargeted.map(row => [row.id, row]))
  const removedIds = new Set(reconcile.removed)
  // 移除后原行已不在列表里，先快照名字用于提示
  const nameById = new Map(draftUnits.value.map(unit => [unit.id, unit.unit_name]))
  draftUnits.value = draftUnits.value
    .filter(unit => !removedIds.has(unit.id))
    .map(unit => {
      const next = retargetById.get(unit.id)
      return next
        ? {
            ...unit,
            weight_unit_id: next.weight_unit_id,
            weight_unit_override_id: next.weight_unit_override_id,
          }
        : unit
    })

  const notices: string[] = []
  if (reconcile.retargeted.length > 0) {
    notices.push(t('products.danglingUnitsRetargeted', {
      names: reconcile.retargeted.map(row => row.unit_name).join(', '),
    }))
  }
  const removedNames = reconcile.removed
    .map(unitId => nameById.get(unitId) ?? '')
    .filter(name => name !== '')
  if (removedNames.length > 0) {
    notices.push(t('products.danglingUnitsRemoved', { names: removedNames.join(', ') }))
  }
  if (notices.length > 0) notify(notices.join(' · '), 'warning')
}

/**
 * 最近一次**选中**的原料 id：草稿单位里的引用指向它。
 *
 * 不能直接用 `form.ingredient_id` / `selectedIngredient`：在搜索框里打字时模型可能先被
 * 清空（用户往往只是想重打），等选中新原料时就读不到「原来引用的是哪个原料的单位」，
 * 于是无从按名字改指向、只能误删。
 */
const lastSelectedIngredientId = ref<number | null>(null)

// 监听选中的原料对象，同步 ingredient_id 到表单
watch(selectedIngredient, (newIngredient) => {
  const previousId = lastSelectedIngredientId.value
  form.value.ingredient_id = newIngredient?.id || null
  // 新增态换原料：草稿单位里引用「旧原料独有单位」的行先改指向同名单位，没有才丢弃
  // （草稿只在本地，改没有服务端副作用；清空选择时不动，避免误改）
  if (newIngredient?.id) {
    if (newIngredient.id !== previousId) {
      reconcileDraftUnitsForIngredient(newIngredient.id, previousId)
    }
    lastSelectedIngredientId.value = newIngredient.id
  }
}, { immediate: true })

// 开启「新增对应原料」后关联原料下拉会被隐藏：清掉已选原料，避免商品仍挂到旧原料。
// 若关联原料里只输入了文字、还没匹配到具体原料，则把这段文字带到「新原料名称」，
// 省得用户重打一遍；已匹配到已有原料时不复制（那是已有原料的名字）。
watch(createNewIngredient, (enabled) => {
  if (!enabled) return
  const typed = ingredientSearch.value.trim()
  if (!selectedIngredient.value && typed && !newIngredient.value.name.trim()) {
    newIngredient.value.name = typed
  }
  selectedIngredient.value = null
})

let searchTimeout: ReturnType<typeof setTimeout> | null = null

const debouncedSearch = () => {
  if (searchTimeout) clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    currentPage.value = 1
    syncToUrl()
    loadProducts()
  }, 300)
}

let loadProductsSequence = 0
const loadProducts = async () => {
  const requestSequence = ++loadProductsSequence
  loading.value = true
  error.value = null
  try {
    const skip = (currentPage.value - 1) * pageSize.value
    const params: Record<string, any> = {
      skip,
      limit: pageSize.value,
      sort_by: 'price_records'  // 按价格记录次数排序
    }
    if (search.value) {
      params.search = search.value
    }
    // 筛选参数
    if (requestFilters.value.ingredient_ids?.length) {
      params.ingredient_ids = requestFilters.value.ingredient_ids.join(',')
    }
    if (requestFilters.value.ingredient_category_ids?.length) {
      params.ingredient_category_ids = requestFilters.value.ingredient_category_ids.join(',')
    }
    // 特殊条件参数
    if (requestFilters.value.special_conditions?.length) {
      for (const cond of requestFilters.value.special_conditions) {
        params[cond] = 'true'
      }
    }
    // 收藏参数（主列表页默认置顶收藏）
    params.favorites_first = 'true'
    if (requestFilters.value.favorites_only === true) {
      params.favorites_only = 'true'
    }

    const response = await api.get('/products/entity', { params })
    if (requestSequence !== loadProductsSequence) return
    items.value = response.items || []
    total.value = response.total || 0
    // 基本数据到位，立即渲染页面
    loading.value = false
    // 后台加载价格和迷你图，互不影响
    loadLatestPrices()
    if (items.value.length > 0) loadProductSparklines()
  } catch (e: any) {
    if (requestSequence !== loadProductsSequence) return
    console.error('Failed to load products', e)
    error.value = getErrorMessage(e, t('products.loadFailed'))
    loading.value = false
  }
}

const handlePageSizeChange = () => {
  currentPage.value = 1
  syncToUrl()
  loadProducts()
}

const onPageChange = (page: number) => {
  currentPage.value = page
  syncToUrl()
  loadProducts()
}

const openPriceDialog = (product: Product) => {
  priceDialogProduct.value = product
  showPriceDialog.value = true
}

let productSparklineSequence = 0
const loadProductSparklines = async () => {
  const requestSequence = ++productSparklineSequence
  const ids = items.value.map((i: Product) => i.id).join(',')
  if (!ids) return
  try {
    const sparklines = await api.get('/sparklines/products', { params: { ids } })
    if (requestSequence !== productSparklineSequence) return
    if (sparklines) {
      items.value = items.value.map((item: any) => ({
        ...item,
        sparkline_data: sparklines[String(item.id)] || undefined
      }))
    }
  } catch (e) {
    console.error('Failed to load product sparkline', e)
  }
}

const onPriceSaved = () => {
  // 价格记录保存成功后无需刷新商品列表
}

const saveItem = async () => {
  const productName = form.value.name.trim()
  if (!productName) return

  saving.value = true
  try {
    if (createNewIngredient.value) {
      // 名称留空或与商品同名 → 仍按商品名称创建；否则按填写的名称创建「对应原料」
      const ingredientName = newIngredient.value.name.trim() || productName
      const payload: Record<string, any> = {
        name: ingredientName,
        reuse_existing: true,
        // 商品由本页创建；不要让原料接口再自动生成一个同名商品
        create_same_name_product: false,
      }
      if (newIngredient.value.category_id) payload.category_id = newIngredient.value.category_id
      if (newIngredient.value.aliases.length > 0) payload.aliases = newIngredient.value.aliases
      try {
        const resp = await api.post('/ingredients', payload)
        const previousIngredientId = lastSelectedIngredientId.value
        form.value.ingredient_id = resp.id
        // 换成新建原料：草稿单位里引用旧原料独有单位的行先按同名改指向（与手动选原料同口径）
        await reconcileDraftUnitsForIngredient(resp.id, previousIngredientId)
        lastSelectedIngredientId.value = resp.id
        loadIngredients()
      } catch (e: any) {
        notify(getErrorMessage(e, t('products.createIngredientFailed')), 'error')
        return
      }
    }
    if (!form.value.ingredient_id) {
      notify(t('products.selectIngredientOrCreate'), 'info')
      return
    }

    // 包装单位换算（袋=1.2kg）→ 单位草稿一行（is_default），随保存一并落库
    upsertSpecDraftFromForm()
    const response = await api.post('/products/entity', form.value)
    // 商品已创建（拿到 id）→ 把自定义单位 / 营养信息草稿一并落库，写**商品层级**
    // （原料只用于关联与引用；勾选「新增对应原料」时也一样）
    const draftResult = await persistEntityDrafts('product', response.id, draftUnits.value, draftNutrients.value, draftNutritionBasis.value)
    items.value.unshift(response)
    total.value++
    showAddDialog.value = false
    createNewIngredient.value = false
    form.value = {
      name: '',
      barcodes: [],
      aliases: [],
      ingredient_id: null,
      spec_group_id: null,
      spec_group_name: '',
      spec_amount: null,
      spec_unit_id: null,
    }
    specPackageUnitId.value = null
    resetNewIngredient()
    selectedIngredient.value = null
    ingredientSearch.value = ''
    resetDrafts()
    for (const notice of buildDraftNotices(t, draftResult, t('common.entityProduct'))) notify(notice.text, notice.color)
    if (returnTo.value) {
      sessionStorage.setItem('barcode-price-return', JSON.stringify(response))
      router.push(returnTo.value)
    }
  } catch (e: any) {
    console.error('Failed to save product', e)
    notify(getErrorMessage(e, t('products.saveProductFailed')), 'error')
  } finally {
    saving.value = false
  }
}

onMounted(() => {
  consumePrefill()
  loadProducts()
  loadIngredients()
  loadCategories()
  loadSpecUnitOptions()
  loadPendingProposals()
  loadFavorites()
  window.addEventListener('app-refresh', loadProducts)
})

onUnmounted(() => {
  window.removeEventListener('app-refresh', loadProducts)
})
</script>
