<template>
  <!-- 顶部导航栏 - 移到 container 外面以便固定 -->
  <v-app-bar elevation="0" color="background" fixed>
    <v-app-bar-nav-icon @click="toggleSidebar(isDesktop)" />
    <v-btn icon="mdi-arrow-left" variant="text" @click="goBack" />
    <v-app-bar-title class="text-h6">
      <div class="d-flex align-center ga-2">
        <span class="text-truncate">{{ overlaidProductName || t('products.detail') }}</span>
        <v-chip size="x-small" variant="tonal" color="primary">{{ t('products.chipLabel') }}</v-chip>
      </div>
    </v-app-bar-title>
    <template #append>
      <CalcContextMenu />
      <!-- 桌面端：按钮平铺 -->
      <template v-if="isDesktop">
        <FavoriteButton :active="favoriteIds.has(productId)" @toggle="onToggleDetailFavorite" />
        <v-btn icon="mdi-tag-plus" variant="text" @click="openQuickPriceDialog" />
        <v-btn icon="mdi-refresh" variant="text" :loading="loading" @click="loadData" />
      </template>
      <!-- 移动端：三点溢出菜单 -->
      <v-menu v-else :close-on-content-click="true" location="bottom end">
        <template #activator="{ props: menuProps }">
          <v-btn icon="mdi-dots-vertical" variant="text" v-bind="menuProps" :loading="loading" />
        </template>
        <v-list density="compact" nav>
          <v-list-item
            :prepend-icon="favoriteIds.has(productId) ? 'mdi-heart' : 'mdi-heart-outline'"
            :base-color="favoriteIds.has(productId) ? 'error' : undefined"
            :title="favoriteIds.has(productId) ? t('favorites.unfavorite') : t('favorites.favorite')"
            @click="onToggleDetailFavorite"
          />
          <v-list-item prepend-icon="mdi-tag-plus" :title="t('products.addPriceRecord')" @click="openQuickPriceDialog" />
          <v-list-item prepend-icon="mdi-refresh" :title="t('products.retry')" @click="loadData" />
        </v-list>
      </v-menu>
    </template>
  </v-app-bar>

  <v-container fluid class="pa-0">
    <!-- 加载中 -->
    <div v-if="loading" class="text-center py-16">
      <v-progress-circular indeterminate color="primary" size="64" />
      <div class="text-body-1 mt-4">{{ t('products.loading') }}</div>
    </div>

    <!-- 错误提示 -->
    <v-alert v-else-if="error" type="error" class="ma-4">
      {{ error }}
      <template #append>
        <v-btn variant="text" @click="loadData">{{ t('products.retry') }}</v-btn>
      </template>
    </v-alert>

    <template v-else-if="product">
      <div class="px-4 pt-4 pb-0">
        <PendingProposalBanner
          :proposals="productPendingProposals"
          :field-labels="productPendingFieldLabels"
          :proposal-labels="pendingItemLabels"
        />
      </div>
      <div class="px-4 pt-4">
      </div>
      <div class="product-layout">
      <!-- 基本信息 -->
      <v-card elevation="0" class="grid-item item-basic-info">
        <v-card-title class="d-flex align-center pb-2">
          <v-icon start color="primary">mdi-information-outline</v-icon>
          {{ t('products.basicInfo') }}
          <v-spacer />
          <template v-if="!editingBasicInfo">
            <v-btn
              icon="mdi-duplicate"
              size="small"
              variant="text"
              color="primary"
              :title="t('products.createVariants')"
              :aria-label="t('products.createVariants')"
              @click="openVariantsDialog"
            />
            <v-btn
              icon="mdi-pencil"
              size="small"
              variant="text"
              color="primary"
              @click="startEditBasicInfo"
            />
          </template>
          <template v-else>
            <v-btn size="small" variant="text" @click="cancelEditBasicInfo">{{ t('products.cancel') }}</v-btn>
            <v-btn size="small" color="primary" variant="text" :loading="saving" @click="saveBasicInfo">{{ t('products.save') }}</v-btn>
          </template>
        </v-card-title>
        <v-divider />
        <v-card-text>
          <!-- 展示模式 -->
          <v-list v-if="!editingBasicInfo" density="compact">
            <v-list-item v-if="product?.spec_group_name">
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-package-variant</v-icon>
              </template>
              <v-list-item-title>{{ t('products.specGroup') }}</v-list-item-title>
              <v-list-item-subtitle>
                <div class="d-flex flex-wrap align-center ga-1">
                  <span class="font-weight-medium">{{ product.spec_group_name }}</span>
                  <v-chip
                    v-for="member in product.spec_group_members || []"
                    :key="member.id"
                    size="x-small"
                    link
                    :color="member.id === product.id ? 'primary' : undefined"
                    :to="`/data/products/${member.id}`"
                  >
                    {{ member.name }}
                  </v-chip>
                </div>
              </v-list-item-subtitle>
            </v-list-item>

            <v-list-item v-if="(product as any)?.spec_amount != null">
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-weight</v-icon>
              </template>
              <v-list-item-title>{{ t('products.specAmount') }}</v-list-item-title>
              <v-list-item-subtitle>
                {{ (product as any).spec_amount }}{{ (product as any).spec_unit_name || '' }}
              </v-list-item-subtitle>
            </v-list-item>

            <v-list-item v-if="overlaidBarcodes.length">
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-barcode</v-icon>
              </template>
              <v-list-item-title>{{ t('products.barcode') }}</v-list-item-title>
              <v-list-item-subtitle class="d-flex flex-wrap ga-1 font-family-monospace">
                <v-chip v-for="(code, index) in overlaidBarcodes" :key="code" size="small" :color="index === 0 ? 'primary' : undefined" variant="tonal">
                  {{ code }}
                </v-chip>
              </v-list-item-subtitle>
            </v-list-item>

            <v-list-item v-if="overlaidIngredientName" @click="goToIngredient" class="cursor-pointer">
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-leaf</v-icon>
              </template>
              <v-list-item-title>{{ t('products.linkedIngredient') }}</v-list-item-title>
              <v-list-item-subtitle class="d-flex align-center">
                <span class="text-primary text-decoration-underline">{{ overlaidIngredientName }}</span>
                <v-icon size="small" color="primary" class="ms-1">mdi-arrow-right</v-icon>
              </v-list-item-subtitle>
            </v-list-item>

            <v-list-item v-if="overlaidAliases?.length">
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-file-document-multiple-outline</v-icon>
              </template>
              <v-list-item-title>{{ t('products.aliases') }}</v-list-item-title>
              <v-list-item-subtitle>
                <v-chip
                  v-for="alias in overlaidAliases!"
                  :key="alias"
                  size="x-small"
                  class="me-1"
                >
                  {{ alias }}
                </v-chip>
              </v-list-item-subtitle>
            </v-list-item>

            <v-list-item v-if="overlaidTags?.length">
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-tag-multiple-outline</v-icon>
              </template>
              <v-list-item-title>{{ t('products.tags') }}</v-list-item-title>
              <v-list-item-subtitle>
                <v-chip
                  v-for="tag in overlaidTags!"
                  :key="tag"
                  size="x-small"
                  class="me-1"
                >
                  {{ tag }}
                </v-chip>
              </v-list-item-subtitle>
            </v-list-item>

            <v-list-item>
              <template #prepend>
                <v-icon size="small" color="medium-emphasis">mdi-calendar</v-icon>
              </template>
              <v-list-item-title>{{ t('products.createdAt') }}</v-list-item-title>
              <v-list-item-subtitle>{{ formatToLocalDateTimeShort(product.created_at) }}</v-list-item-subtitle>
            </v-list-item>
          </v-list>

          <!-- 编辑模式 -->
          <v-form v-else @submit.prevent="saveBasicInfo">
            <v-text-field
              v-model="basicEditForm.name"
              :label="t('products.nameRequired')"
              variant="outlined"
              density="compact"
              required
              class="mb-2"
            />
            <!-- 规格预览：名称里检测到净含量/包装量时一键采用；也可手动维护 -->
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
            <div class="d-flex ga-2 mb-3">
              <v-autocomplete
                v-model="basicEditForm.spec_package_unit_id"
                :items="packUnitOptions"
                item-title="title"
                item-value="id"
                :label="t('products.specPackageUnit')"
                :no-data-text="t('products.inputKeyword')"
                variant="outlined"
                density="compact"
                clearable
              />
              <v-text-field
                v-model.number="basicEditForm.spec_amount"
                :label="t('products.specAmount')"
                type="number"
                min="0"
                step="any"
                variant="outlined"
                density="compact"
                clearable
                style="max-width: 28%"
              />
              <v-autocomplete
                v-model="basicEditForm.spec_unit_id"
                :items="specUnitOptions"
                item-title="title"
                item-value="id"
                :label="t('products.specUnit')"
                :no-data-text="t('products.inputKeyword')"
                variant="outlined"
                density="compact"
                clearable
              />
            </div>
            <v-autocomplete
              v-model="selectedIngredient"
              v-model:search="ingredientSearch"
              :items="ingredients"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('products.linkedIngredientRequired')"
              variant="outlined"
              density="compact"
              required
              :loading="loadingIngredients"
              :no-data-text="ingredientSearch ? t('products.noMatchingIngredient') : t('products.inputKeyword')"
              :placeholder="t('products.searchIngredientPlaceholder')"
              clearable
              return-object
              auto-select-first
              hide-selected
              :custom-filter="() => true"
              class="mb-3"
            >
              <template #item="{ props, item }">
                <v-list-item v-bind="props">
                  <v-list-item-subtitle v-if="item.raw.aliases && item.raw.aliases.length > 0">
                    {{ t('products.aliases') }}: {{ item.raw.aliases.join(', ') }}
                  </v-list-item-subtitle>
                </v-list-item>
              </template>
            </v-autocomplete>
            <v-select
              v-model="basicEditForm.spec_group_id"
              :items="specGroupOptions"
              item-title="name"
              item-value="id"
              :label="t('products.specGroup')"
              :no-data-text="t('products.specGroupNoData')"
              variant="outlined"
              density="compact"
              clearable
              class="mb-3"
            />
            <ProductBarcodesEditor
              v-model="basicEditForm.barcodes"
              :loading="barcodeLookupLoading"
              class="mb-3"
              @added="handleBarcodeLookup"
            />
            <v-combobox
              v-model="basicEditForm.tags"
              :label="t('products.tags')"
              variant="outlined"
              density="compact"
              multiple
              chips
              closable-chips
            />
            <v-combobox
              v-model="basicEditForm.aliases"
              :label="t('products.aliases')"
              variant="outlined"
              density="compact"
              multiple
              chips
              closable-chips
              :hint="t('products.aliasesHint')"
            />
            <!-- 价格权重区（与上方分隔，避免 hint 贴连） -->
            <div class="mt-4">
              <!-- 全局权重：仅管理员可改；普通用户整块不渲染 -->
              <div v-if="userStore.user?.is_admin" class="mb-4">
                <div class="text-caption text-medium-emphasis mb-1">
                  {{ t('products.globalPriceWeight') }} <span class="text-disabled">{{ t('products.globalPriceWeightHint') }}</span>
                </div>
                <v-slider
                  v-model="basicEditForm.priceWeight"
                  :min="0"
                  :max="100"
                  :step="1"
                  thumb-label
                  color="primary"
                >
                  <template #thumb-label="{ modelValue }">{{ modelValue }}</template>
                  <template #append>
                    <v-chip size="small" label>{{ basicEditForm.priceWeight }}</v-chip>
                  </template>
                </v-slider>
              </div>
              <!-- 我的权重覆盖：开关 + 滑块（所有人可设） -->
              <div>
                <v-switch
                  v-model="basicEditForm.myWeightEnabled"
                  :label="t('products.overrideGlobalWeight')"
                  density="compact"
                  color="tertiary"
                  hide-details
                />
                <div class="text-caption text-medium-emphasis mb-1">
                  {{ t('products.globalDefault', { value: basicEditForm.globalWeightReadOnly }) }}
                </div>
                <v-slider
                  v-if="basicEditForm.myWeightEnabled"
                  v-model="basicEditForm.myWeight"
                  :min="0"
                  :max="100"
                  :step="1"
                  thumb-label
                  color="tertiary"
                >
                  <template #thumb-label="{ modelValue }">{{ modelValue }}</template>
                  <template #append>
                    <v-chip size="small" label color="tertiary">{{ basicEditForm.myWeight }}</v-chip>
                  </template>
                </v-slider>
              </div>
            </div>
          </v-form>
        </v-card-text>
      </v-card>

      <!-- 最新价格卡片 -->
      <v-card elevation="0" class="grid-item item-latest-price" v-if="product.latest_price">
        <v-card-title class="d-flex align-center pb-2">
          <v-icon start color="tertiary">mdi-cash</v-icon>
          {{ t('products.latestPrice') }}
        </v-card-title>
        <v-divider />
        <v-card-text class="py-6">
          <div class="d-flex align-center ga-4 flex-wrap">
            <div class="text-h3 font-weight-bold text-tertiary">
              {{ formatMoney(Number(product.latest_price), userCurrency) }}<span v-if="product.latest_price_unit" class="text-h6 font-weight-regular"> / {{ product.latest_price_unit }}</span>
            </div>
            <template v-if="latestRecordStats">
              <v-divider vertical class="d-none d-sm-flex" />
              <div class="text-center">
                <div class="text-caption text-medium-emphasis">{{ t('products.range') }}</div>
                <div class="text-subtitle-1 font-weight-bold">
                  {{ formatMoney(latestRecordStats.min, userCurrency) }} - {{ formatMoney(latestRecordStats.max, userCurrency) }} / {{ chartUnit }}
                </div>
              </div>
              <div v-if="latestRecordStats.count" class="text-center">
                <div class="text-caption text-medium-emphasis">{{ t('products.recordCount') }}</div>
                <div class="text-subtitle-1 font-weight-bold">{{ latestRecordStats.count }}</div>
              </div>
            </template>
          </div>
          <div class="text-caption text-medium-emphasis mt-2">
            {{ formatToLocalDate(product.latest_price_date) }}
          </div>
        </v-card-text>

        <!-- 各商家/各地区最新价格（维度切换：默认商家，有 ≥2 个有数据地区时可切地区） -->
        <!-- 加载中 -->
        <template v-if="loadingMerchantPrices">
          <v-divider />
          <v-card-text class="text-center py-4">
            <v-progress-circular indeterminate size="18" class="me-2" />
            <span class="text-caption text-medium-emphasis">{{ t('products.loadingMerchantPrices') }}</span>
          </v-card-text>
        </template>
        <!-- 各地区价格（与商家卡同布局） -->
        <template v-else-if="priceDimension === 'region'">
          <v-divider />
          <v-card-text class="pa-3">
            <div class="d-flex align-center mb-2">
              <div class="text-caption text-medium-emphasis">{{ t('products.regionPrices') }}</div>
              <v-btn-toggle
                v-if="hasRegionComparison"
                v-model="priceDimension"
                mandatory
                density="compact"
                variant="outlined"
                divided
                class="ms-2"
              >
                <v-btn value="merchant" size="x-small">{{ t('charts.byMerchant') }}</v-btn>
                <v-btn value="region" size="x-small">{{ t('charts.byRegion') }}</v-btn>
              </v-btn-toggle>
            </div>
            <div v-if="loadingRegionPrices" class="text-center py-4">
              <v-progress-circular indeterminate size="18" />
            </div>
            <div v-else-if="regionPriceCards.length" class="merchant-price-list">
              <div
                v-for="card in regionPriceCards"
                :key="card.regionId"
                class="merchant-price-item"
                :class="{ 'merchant-price-lowest': card.isLowest, 'merchant-price-stale': card.isStale }"
                style="position: relative"
              >
                <SparklineBackground
                  v-if="card.trend.length >= 2"
                  :data="card.trend"
                  color="tertiary"
                />
                <div class="merchant-price-name text-truncate" style="position: relative; z-index: 1">{{ card.name }}</div>
                <div class="merchant-price-value" style="position: relative; z-index: 1">
                  <span class="font-weight-bold" :class="card.isLowest ? 'text-success' : ''">
                    {{ formatMoney(card.price, userCurrency) }}<span v-if="card.unit" class="text-caption font-weight-regular"> / {{ card.unit }}</span>
                  </span>
                </div>
                <div v-if="card.isStale" class="merchant-price-date" style="position: relative; z-index: 1">
                  {{ t('compare.staleRecord', { days: card.daysSince ?? 0 }) }}
                </div>
                <div v-if="card.isLowest" class="merchant-price-badge">
                  <v-chip size="x-small" color="success" variant="flat" label>{{ t('products.lowest') }}</v-chip>
                </div>
              </div>
            </div>
            <div v-else class="text-caption text-medium-emphasis py-2">{{ t('compare.noRegionData') }}</div>
          </v-card-text>
        </template>
        <template v-else-if="merchantPrices.length > 0">
          <v-divider />
          <v-card-text class="pa-3">
            <div class="d-flex align-center mb-2">
              <div class="text-caption text-medium-emphasis">{{ t('products.merchantPrices') }}</div>
              <v-btn-toggle
                v-if="hasRegionComparison"
                v-model="priceDimension"
                mandatory
                density="compact"
                variant="outlined"
                divided
                class="ms-2"
              >
                <v-btn value="merchant" size="x-small">{{ t('charts.byMerchant') }}</v-btn>
                <v-btn value="region" size="x-small">{{ t('charts.byRegion') }}</v-btn>
              </v-btn-toggle>
            </div>
            <div class="merchant-price-list">
              <div
                v-for="mp in merchantPrices"
                :key="mp.merchant_id"
                class="merchant-price-item"
                :class="{ 'merchant-price-lowest': mp.is_lowest, 'merchant-price-stale': mp.is_stale }"
                style="position: relative"
              >
                <SparklineBackground
                  v-if="mp.sparkline_data"
                  :data="mp.sparkline_data"
                  color="tertiary"
                />
                <div class="merchant-price-name text-truncate" style="position: relative; z-index: 1">{{ mp.merchant_name }}</div>
                <div class="merchant-price-value" style="position: relative; z-index: 1">
                  <span class="font-weight-bold" :class="mp.is_lowest ? 'text-success' : ''">
                    <PriceWithConvert :price="mp.price" :currency="mp.currency || 'CNY'" :exchange-rate="mp.exchange_rate" />
                  </span>
                </div>
                <div v-if="mp.recorded_at" class="merchant-price-date" style="position: relative; z-index: 1">
                  {{ formatToLocalDate(mp.recorded_at) }}
                </div>
                <div v-if="mp.is_lowest" class="merchant-price-badge">
                  <v-chip size="x-small" color="success" variant="flat" label>{{ t('products.lowest') }}</v-chip>
                </div>
              </div>
            </div>
          </v-card-text>
        </template>
      </v-card>

      <!-- Group 2: 单位与密度 | 价格趋势（行不对齐，独立高度） -->
      <div class="group-mid-wrapper">
        <div class="group-mid-left">
          <!-- 单位与密度管理卡片 -->
          <v-card elevation="0" class="grid-item item-units">
            <v-card-title class="d-flex align-center pb-2">
              <v-icon start color="secondary">mdi-ruler</v-icon>
              {{ t('products.unitsAndDensity') }}
            </v-card-title>
            <v-divider />

            <!-- 自定义单位列表 -->
            <v-card-text class="pb-0">
              <div class="d-flex align-center mb-2">
                <span class="text-body-2 font-weight-medium">{{ t('products.customUnits') }}</span>
                <v-spacer />
                <v-btn
                  size="small"
                  variant="text"
                  color="primary"
                  prepend-icon="mdi-plus"
                  @click="openUnitDialog()"
                >
                  {{ t('products.addUnit') }}
                </v-btn>
              </div>

              <!-- 待配置单位（来自菜谱的 count 类型单位，尚未映射） -->
              <div v-if="unmappedUnits.length > 0" class="mb-3">
                <div class="text-caption text-medium-emphasis mb-1">
                  {{ t('products.pendingUnitsHint') }}
                </div>
                <v-chip
                  v-for="item in unmappedUnits"
                  :key="item.unit_id"
                  size="small"
                  variant="outlined"
                  color="warning"
                  class="me-1 mb-1"
                  style="cursor: pointer"
                  @click="quickAddUnmappedUnit(item)"
                >
                  {{ item.unit_name }}
                  <span class="text-caption ms-1">({{ item.usage_count }})</span>
                </v-chip>
              </div>

              <div v-if="loadingUnits" class="text-center py-4">
                <v-progress-circular indeterminate color="primary" size="24" />
              </div>

              <v-list v-else-if="mergedEntityUnits.length > 0" density="compact" class="pa-0">
                <v-list-item
                  v-for="unit in mergedEntityUnits"
                  :key="unit.id"
                  class="px-0"
                >
                  <template #prepend>
                    <v-chip size="small" :variant="(unit as any)._pending ? 'outlined' : 'tonal'" :color="(unit as any)._pending ? 'info' : 'primary'" class="me-3">
                      {{ unit.unit_name }}
                    </v-chip>
                  </template>
                  <v-list-item-title class="text-body-2">
                    <span v-if="overrideWeightDisplay(unit)">
                      <v-icon size="x-small">{{ hasVolumeLeaf(unit) ? 'mdi-cup-water' : 'mdi-weight' }}</v-icon>
                      {{ overrideWeightDisplay(unit) }}
                    </span>
                    <v-chip v-if="(unit as any)._pending" size="x-small" color="info" variant="tonal" class="ms-1">{{ t('products.pending') }}</v-chip>
                  </v-list-item-title>
                  <v-list-item-subtitle class="text-caption">
                    <template v-if="unit.is_default">
                      <span class="text-primary">{{ t('products.defaultUnit') }}</span>
                      <span class="mx-1">·</span>
                    </template>
                    <span class="text-medium-emphasis">{{ unit.source === 'import' ? t('products.sourceAuto') : t('products.sourceManual') }}</span>
                  </v-list-item-subtitle>
                  <template #append>
                    <v-btn
                      v-if="!(unit as any)._pending"
                      icon="mdi-pencil"
                      size="x-small"
                      variant="text"
                      color="primary"
                      @click.stop="openUnitDialog(unit)"
                    />
                    <v-btn
                      v-if="!(unit as any)._pending"
                      icon="mdi-delete"
                      size="x-small"
                      variant="text"
                      color="error"
                      @click.stop="deleteEntityUnit(unit.id)"
                    />
                  </template>
                </v-list-item>
              </v-list>

              <div v-else class="text-center py-4">
                <v-icon size="32" color="medium-emphasis">mdi-ruler</v-icon>
                <div class="text-caption text-medium-emphasis mt-1">{{ t('products.noCustomUnits') }}</div>
              </div>
            </v-card-text>

            <v-divider class="mx-4" />

            <!-- 密度管理 -->
            <v-card-text>
              <div class="d-flex align-center mb-2">
                <span class="text-body-2 font-weight-medium">{{ t('products.densityInfo') }}</span>
                <v-spacer />
                <v-btn
                  v-if="!displayDensity"
                  size="small"
                  variant="text"
                  color="primary"
                  prepend-icon="mdi-plus"
                  @click="openDensityDialog()"
                >
                  {{ t('products.setDensity') }}
                </v-btn>
                <template v-else-if="!(displayDensity as any)._pending">
                  <v-btn
                    icon="mdi-pencil"
                    size="x-small"
                    variant="text"
                    color="primary"
                    class="me-1"
                    @click="openDensityDialog(entityDensity)"
                  />
                  <v-btn
                    icon="mdi-delete"
                    size="x-small"
                    variant="text"
                    color="error"
                    @click="deleteDensity(entityDensity!.id)"
                  />
                </template>
              </div>

              <div v-if="displayDensity" class="d-flex align-center py-2">
                <v-icon size="small" color="medium-emphasis" class="me-2">mdi-water</v-icon>
                <span class="text-body-2">
                  {{ displayDensityValue }}
                </span>
                <v-chip
                  size="x-small"
                  variant="tonal"
                  color="primary"
                  class="ms-1 cursor-pointer"
                  @click="toggleDisplayDensityUnit"
                  :title="t('products.toggleDensityUnit', { unit: densityDisplayUnit === 'g/cm3' ? 'kg/m³' : 'g/cm³' })"
                >
                  {{ densityDisplayUnit === 'g/cm3' ? 'g/cm³' : 'kg/m³' }}
                  <v-icon end size="x-small">mdi-swap-horizontal</v-icon>
                </v-chip>
                <v-chip v-if="(displayDensity as any)._pending" size="x-small" color="info" variant="tonal" class="ms-1">{{ t('products.pending') }}</v-chip>
                <span v-if="displayDensity.temperature" class="text-caption text-medium-emphasis ms-2">
                  ({{ displayDensity.temperature }}°C)
                </span>
                <span v-if="displayDensity.source" class="text-caption text-medium-emphasis ms-2">
                  {{ t('products.source') }}: {{ displayDensity.source }}
                </span>
              </div>
              <div v-else class="text-center py-4">
                <v-icon size="32" color="medium-emphasis">mdi-water-off</v-icon>
                <div class="text-caption text-medium-emphasis mt-1">{{ t('products.noDensity') }}</div>
              </div>
            </v-card-text>

            <v-divider class="mx-4" />
            <v-card-text>
              <EntityQuantityLinksSection
                entity-type="product"
                :entity-id="product?.id || 0"
                :entity-name="product?.name"
                :ingredient-id="product?.ingredient_id"
                :ingredient-name="product?.ingredient_name"
              />
            </v-card-text>
          </v-card>
        </div>
        <div class="group-mid-right">
          <!-- 价格趋势图表 -->
          <PriceTrendChart
            v-if="product"
            :title="t('products.priceTrend')"
            icon="mdi-chart-line"
            icon-color="tertiary"
            :unit="chartUnit"
            :empty-text="t('products.noPriceHistory')"
            :data="chartData"
            :comparison-series="priceDimension === 'region' ? regionComparisonSeries : merchantComparisonSeries"
            :compare-label="priceDimension === 'region' ? t('charts.byRegion') : undefined"
            :loading="loadingChartPrices"
            color="#ff9800"
            class="grid-item item-price-trend"
            @filter-change="onPriceTrendFilterChange"
          />
        </div>
      </div>

      <!-- 价格记录列表 -->
      <v-card elevation="0" class="grid-item item-price-records">
        <v-card-title class="d-flex align-center pb-2">
          <v-icon start color="primary">mdi-history</v-icon>
          {{ t('products.priceRecords') }}
          <v-spacer />
          <v-btn
            v-if="priceRecords.length > 0"
            size="small"
            variant="text"
            color="primary"
            @click="openAddPriceDialog"
          >
            {{ t('products.addRecord') }}
          </v-btn>
        </v-card-title>
        <v-divider />

        <!-- 价格记录加载中 -->
        <div v-if="loadingPrices" class="text-center py-8">
          <v-progress-circular indeterminate color="primary" size="32" />
        </div>

        <!-- 价格记录列表 -->
        <v-list v-else-if="priceRecords.length > 0" lines="two">
          <v-list-item v-for="record in priceRecords" :key="record.id">
            <template #prepend>
              <v-avatar color="tertiary-container" size="40">
                <v-icon color="tertiary">mdi-receipt-text</v-icon>
              </v-avatar>
            </template>

            <v-list-item-title>
              <PriceWithConvert :price="record.price" :currency="record.currency || 'CNY'" :exchange-rate="record.exchange_rate" /> / {{ formatQuantity(record.original_quantity, localeStore.effectiveFormatLocale) }} {{ record.original_unit }}<template v-if="massJinNote(record.original_quantity, record.original_unit)"> <span class="text-medium-emphasis">{{ t('prices.jinAnnotation', { value: massJinNote(record.original_quantity, record.original_unit) }) }}</span></template>
            </v-list-item-title>
            <v-list-item-subtitle>
              <template v-if="record.merchant_name">
                {{ record.merchant_name }} ·
              </template>
              {{ formatToLocalDateTimeShort(record.recorded_at) }}
            </v-list-item-subtitle>

            <template #append>
              <div class="d-flex ga-1">
                <v-btn
                  v-if="record.is_owner || userStore.user?.is_admin"
                  icon="mdi-pencil"
                  size="small"
                  variant="text"
                  color="primary"
                  @click="openEditPriceDialog(record)"
                />
                <v-btn
                  v-if="record.is_owner || userStore.user?.is_admin"
                  icon="mdi-delete"
                  size="small"
                  variant="text"
                  color="error"
                  @click="deletePriceRecord(record.id)"
                />
              </div>
            </template>
          </v-list-item>
        </v-list>

        <!-- 空状态 -->
        <v-card-text v-else class="text-center py-8">
          <v-icon size="64" color="medium-emphasis">mdi-receipt-text-outline</v-icon>
          <div class="text-body-1 text-medium-emphasis mt-4">{{ t('products.noPriceRecords') }}</div>
          <v-btn
            color="primary"
            variant="tonal"
            class="mt-4"
            prepend-icon="mdi-plus"
            @click="openAddPriceDialog"
          >
            {{ t('products.addPriceRecord') }}
          </v-btn>
        </v-card-text>

        <!-- 分页器 -->
        <div v-if="priceTotal > 0" class="d-flex flex-wrap justify-center align-center ga-2 py-4">
          <v-pagination
            v-model="pricePage"
            :length="priceTotalPages"
            :total-visible="3"
            rounded="circle"
            density="comfortable"
          />
          <span class="text-caption text-medium-emphasis">{{ t('products.priceTotal', { count: priceTotal }) }}</span>
        </div>
      </v-card>

      <!-- 营养数据卡片（有数据） -->
      <v-card elevation="0" class="grid-item item-nutrition" v-if="nutritionData">
        <v-card-title class="d-flex align-center pb-2">
          <v-icon start color="success">mdi-food-apple-outline</v-icon>
          {{ t('products.nutrition') }}
          <v-chip
            v-if="product?.spec_group_id"
            size="x-small"
            color="primary"
            variant="tonal"
            class="ms-2"
          >
            {{ t('products.specGroupSharedNutrition', { name: product.spec_group_name }) }}
          </v-chip>
          <span class="text-caption text-medium-emphasis ms-2">{{ nutritionBasisLabel }}</span>
          <v-spacer />
          <template v-if="!editingNutrition">
            <v-btn
              v-if="otherNutrientsCount > 0"
              size="small"
              variant="text"
              color="primary"
              class="text-caption"
              @click="showAllNutrients = !showAllNutrients"
            >
              {{ showAllNutrients ? t('products.collapse') : t('products.expand', { count: otherNutrientsCount }) }}
              <v-icon :icon="showAllNutrients ? 'mdi-chevron-up' : 'mdi-chevron-down'" end />
            </v-btn>
            <v-btn
              icon="mdi-pencil"
              size="small"
              variant="text"
              color="primary"
              @click="startEditNutrition"
            />
            <v-btn size="small" variant="text" color="primary" prepend-icon="mdi-database-search"
              @click="usdaDialog = true">{{ t('products.matchUsda') }}</v-btn>
          </template>
          <template v-else>
            <v-btn size="small" variant="text" @click="cancelEditNutrition">{{ t('products.cancel') }}</v-btn>
            <v-btn size="small" color="primary" variant="text" :loading="savingNutrition" @click="saveNutritionEdit">{{ t('products.save') }}</v-btn>
          </template>
        </v-card-title>
        <v-divider />

        <!-- 展示模式 -->
        <v-card-text v-if="!editingNutrition" class="pa-0">
          <div class="nutrition-header d-flex py-2 border-bottom">
            <div class="text-caption text-medium-emphasis ps-4 flex-grow-1">{{ t('products.nutrients') }}</div>
            <div class="text-caption text-medium-emphasis text-end pe-4" style="min-width: 80px">{{ t('products.quantity') }}</div>
            <div class="text-caption text-medium-emphasis text-end pe-4" style="min-width: 60px">{{ t('products.nrv') }}</div>
          </div>
          <div
            v-for="item in displayNutritionItems"
            :key="item.key"
            class="nutrition-row d-flex py-2"
            :class="{ 'border-bottom': item.key !== displayNutritionItems[displayNutritionItems.length - 1].key }"
          >
            <div class="text-body-2 ps-4 flex-grow-1">{{ item.label }}</div>
            <div class="text-body-2 text-end pe-4" style="min-width: 80px">
              {{ formatNutritionValue(getNutritionValue(item), getNutritionUnit(item) || item.unit) }}
            </div>
            <div class="text-body-2 text-end pe-4" style="min-width: 60px">
              {{ formatNumber(getNutritionNRV(item), localeStore.effectiveFormatLocale) }}%
            </div>
          </div>

          <div class="mt-4 text-caption text-medium-emphasis ps-4">
            {{ t('products.nrvDescription') }}
          </div>
        </v-card-text>

        <!-- 编辑模式 -->
        <v-card-text v-else class="pa-0">
          <div class="pa-2">
            <NutritionBasisField
              v-model:amount="nutritionBasis.amount"
              v-model:unit="nutritionBasis.unit"
              :options="nutritionBasisOptions"
            />
          </div>
          <div class="nutrition-edit-table py-2 px-2 header-row border-bottom">
            <div class="text-caption text-medium-emphasis ps-2">{{ t('products.nutrients') }}</div>
            <div class="text-caption text-medium-emphasis text-end">{{ t('products.quantity') }}</div>
            <div class="text-caption text-medium-emphasis text-end">{{ t('products.unit') }}</div>
            <div></div>
          </div>
          <div
            v-for="(entry, index) in nutritionEditItems"
            :key="index"
            class="nutrition-edit-table align-center py-1 px-2"
            :class="{ 'border-bottom': index !== nutritionEditItems.length - 1 }"
          >
            <div class="ps-1 pe-1">
              <v-autocomplete
                :model-value="entry.key"
                :items="getNutrientOptionsForRow(entry.key)"
                item-title="label"
                item-value="key"
                variant="outlined"
                density="compact"
                hide-details
                :placeholder="t('products.chooseNutrient')"
                class="nutrition-edit-input"
                @update:model-value="(v: string) => onNutrientKeyChange(index, v)"
              >
                <template #item="{ props, item }">
                  <v-list-item v-bind="props" :subtitle="item.raw.defaultUnit" />
                </template>
              </v-autocomplete>
            </div>
            <div class="px-1">
              <v-text-field
                v-model.number="entry.value"
                variant="outlined"
                density="compact"
                hide-details
                type="number"
                placeholder="0"
                class="nutrition-edit-input text-end"
              />
            </div>
            <div class="px-1">
              <v-select
                v-model="entry.unit"
                :items="entry.units"
                variant="outlined"
                density="compact"
                hide-details
                class="nutrition-edit-input"
                @update:model-value="(v: string) => onUnitChange(index, v)"
              />
            </div>
            <div class="text-center">
              <v-btn
                icon="mdi-delete"
                size="x-small"
                variant="text"
                color="error"
                density="compact"
                @click="removeNutrientEditItem(index)"
              />
            </div>
          </div>
          <!-- 空状态指引 -->
          <div v-if="nutritionEditItems.length === 0" class="text-center py-4">
            <span class="text-caption text-medium-emphasis">{{ t('products.noNutrients') }}</span>
          </div>
          <div class="pa-3 d-flex align-center flex-wrap">
            <v-btn
              size="small"
              variant="tonal"
              color="primary"
              prepend-icon="mdi-plus"
              @click="addEmptyNutrientRow"
            >
              {{ t('products.addNutrient') }}
            </v-btn>
            <NutritionLabelScanButton class="ms-4" @scanned="applyNutritionScan" />
          </div>
        </v-card-text>
      </v-card>

      <!-- 营养数据卡片（无数据） -->
      <v-card v-else elevation="0" class="grid-item item-nutrition">
        <v-card-title class="d-flex align-center pb-2">
          <v-icon start color="success">mdi-food-apple-outline</v-icon>
          {{ t('products.nutrition') }}
          <v-chip
            v-if="product?.spec_group_id"
            size="x-small"
            color="primary"
            variant="tonal"
            class="ms-2"
          >
            {{ t('products.specGroupSharedNutrition', { name: product.spec_group_name }) }}
          </v-chip>
          <span class="text-caption text-medium-emphasis ms-2">{{ nutritionBasisLabel }}</span>
          <v-spacer />
          <v-btn
            v-if="!loadingNutrition"
            icon="mdi-pencil"
            size="small"
            variant="text"
            color="primary"
            @click="startEditNutrition"
          />
          <v-btn v-if="!loadingNutrition" size="small" variant="text" color="primary" prepend-icon="mdi-database-search"
            @click="usdaDialog = true">{{ t('products.matchUsda') }}</v-btn>
        </v-card-title>
        <v-divider />
        <!-- 懒加载中状态 -->
        <v-card-text v-if="loadingNutrition && !editingNutrition" class="text-center py-6">
          <v-progress-circular indeterminate size="28" />
          <div class="text-body-2 text-medium-emphasis mt-2">{{ t('products.loading') }}</div>
        </v-card-text>
        <v-card-text v-else-if="!editingNutrition" class="text-center py-8">
          <v-icon size="48" color="medium-emphasis">mdi-food-apple-outline</v-icon>
          <div class="text-body-2 text-medium-emphasis mt-2">{{ t('products.noNutritionData') }}</div>
          <div class="text-caption text-medium-emphasis mt-1">{{ t('products.clickEditAdd') }}</div>
        </v-card-text>
        <v-card-text v-else class="pa-0">
          <div class="pa-2">
            <NutritionBasisField
              v-model:amount="nutritionBasis.amount"
              v-model:unit="nutritionBasis.unit"
              :options="nutritionBasisOptions"
            />
          </div>
          <div class="nutrition-edit-table py-2 px-2 header-row border-bottom">
            <div class="text-caption text-medium-emphasis ps-2">{{ t('products.nutrients') }}</div>
            <div class="text-caption text-medium-emphasis text-end">{{ t('products.quantity') }}</div>
            <div class="text-caption text-medium-emphasis text-end">{{ t('products.unit') }}</div>
            <div></div>
          </div>
          <div
            v-for="(entry, index) in nutritionEditItems"
            :key="index"
            class="nutrition-edit-table align-center py-1 px-2"
            :class="{ 'border-bottom': index !== nutritionEditItems.length - 1 }"
          >
            <div class="ps-1 pe-1">
              <v-autocomplete
                :model-value="entry.key"
                :items="getNutrientOptionsForRow(entry.key)"
                item-title="label"
                item-value="key"
                variant="outlined"
                density="compact"
                hide-details
                :placeholder="t('products.chooseNutrient')"
                class="nutrition-edit-input"
                @update:model-value="(v: string) => onNutrientKeyChange(index, v)"
              >
                <template #item="{ props, item }">
                  <v-list-item v-bind="props" :subtitle="item.raw.defaultUnit" />
                </template>
              </v-autocomplete>
            </div>
            <div class="px-1">
              <v-text-field
                v-model.number="entry.value"
                variant="outlined"
                density="compact"
                hide-details
                type="number"
                placeholder="0"
                class="nutrition-edit-input text-end"
              />
            </div>
            <div class="px-1">
              <v-select
                v-model="entry.unit"
                :items="entry.units"
                variant="outlined"
                density="compact"
                hide-details
                class="nutrition-edit-input"
                @update:model-value="(v: string) => onUnitChange(index, v)"
              />
            </div>
            <div class="text-center">
              <v-btn icon="mdi-delete" size="x-small" variant="text" color="error" density="compact" @click="removeNutrientEditItem(index)" />
            </div>
          </div>
          <div v-if="nutritionEditItems.length === 0" class="text-center py-4">
            <span class="text-caption text-medium-emphasis">{{ t('products.noNutrients') }}</span>
          </div>
          <div class="pa-3">
            <div class="d-flex align-center flex-wrap mb-3">
              <v-btn size="small" variant="tonal" color="primary" prepend-icon="mdi-plus" @click="addEmptyNutrientRow">
                {{ t('products.addNutrient') }}
              </v-btn>
              <NutritionLabelScanButton class="ms-4" @scanned="applyNutritionScan" />
            </div>
            <div class="d-flex justify-end mt-3">
              <v-btn size="small" variant="text" @click="cancelEditNutrition">{{ t('products.cancel') }}</v-btn>
              <v-btn size="small" color="primary" variant="text" :loading="savingNutrition" @click="saveNutritionEdit">{{ t('products.save') }}</v-btn>
            </div>
          </div>
        </v-card-text>
      </v-card>
      </div>

      <!-- 添加/编辑单位对话框 -->
      <v-dialog v-model="showUnitDialog" max-width="450">
        <v-card>
          <v-card-title class="d-flex align-center pa-4">
            <span class="text-h6">{{ unitForm.id ? t('products.editUnit') : t('products.addUnitTitle') }}</span>
            <v-spacer />
            <v-btn
              icon="mdi-close"
              variant="text"
              size="small"
              :aria-label="t('common.close')"
              @click="showUnitDialog = false"
            />
          </v-card-title>
          <v-card-text>
            <v-form @submit.prevent="saveEntityUnit">
              <v-text-field
                v-model="unitForm.unit_name"
                :label="t('products.unitName')"
                variant="outlined"
                :placeholder="t('products.unitNamePlaceholder')"
                required
                class="mb-3"
              />
              <v-row dense class="mb-0">
                <v-col cols="5" class="py-0">
                  <v-text-field
                    v-model="unitForm.weight_per_unit"
                    :label="t('products.unitWeightValueLabel')"
                    variant="outlined"
                    density="comfortable"
                    type="number"
                    :hint="unitWeightKind === 'volume' ? t('products.volumeHint') : t('products.weightHint')"
                    persistent-hint
                  />
                </v-col>
                <v-col cols="7" class="py-0">
                  <v-select
                    v-model="unitForm.weight_unit"
                    :items="unitWeightUnitOptions"
                    :label="t('products.unitWeightUnitLabel')"
                    variant="outlined"
                    density="comfortable"
                    clearable
                    :hint="t('products.unitWeightUnitHint')"
                    persistent-hint
                  />
                </v-col>
              </v-row>
              <div class="mb-3" />
              <v-alert
                v-if="volumePreviewText"
                density="compact"
                type="info"
                variant="tonal"
                class="mb-3"
              >
                {{ volumePreviewText }}
              </v-alert>
              <v-checkbox
                v-model="unitForm.is_default"
                :label="t('products.setDefaultUnit')"
                density="compact"
                hide-details
              />
            </v-form>
          </v-card-text>
          <v-card-actions class="pa-4 pt-0">
            <v-spacer />
            <v-btn @click="showUnitDialog = false">{{ t('products.cancel') }}</v-btn>
            <v-btn color="primary" :loading="savingUnit" @click="saveEntityUnit">{{ t('products.save') }}</v-btn>
          </v-card-actions>
        </v-card>
      </v-dialog>

      <!-- 添加/编辑密度对话框 -->
      <v-dialog v-model="showDensityDialog" max-width="450">
        <v-card>
          <v-card-title class="d-flex align-center pa-4">
            <span class="text-h6">{{ densityForm.id ? t('products.editDensity') : t('products.setDensityTitle') }}</span>
            <v-spacer />
            <v-btn
              icon="mdi-close"
              variant="text"
              size="small"
              :aria-label="t('common.close')"
              @click="showDensityDialog = false"
            />
          </v-card-title>
          <v-card-text>
            <v-form @submit.prevent="saveDensity">
              <div class="d-flex align-start ga-2 mb-3">
                <v-text-field
                  v-model.number="densityForm.density"
                  :label="t('products.density', { unit: densityInputUnitLabel })"
                  variant="outlined"
                  type="number"
                  required
                  class="flex-grow-1"
                />
                <v-btn-toggle
                  v-model="densityInputUnit"
                  mandatory
                  color="primary"
                  density="compact"
                  variant="outlined"
                  divided
                  class="mt-2"
                >
                  <v-btn value="g/cm3" size="small">g/cm³</v-btn>
                  <v-btn value="kg/m3" size="small">kg/m³</v-btn>
                </v-btn-toggle>
              </div>
              <v-text-field
                v-model.number="densityForm.temperature"
                :label="t('products.referenceTemperature')"
                variant="outlined"
                type="number"
                class="mb-3"
              />
              <v-text-field
                v-model="densityForm.source"
                :label="t('products.source')"
                variant="outlined"
                :placeholder="t('products.sourcePlaceholder')"
                class="mb-3"
              />
              <div class="mb-1 text-caption text-medium-emphasis">{{ t('products.densityPresets') }}</div>
              <div>
                <v-chip
                  v-for="preset in densityPresets"
                  :key="preset.labelKey"
                  size="small"
                  variant="outlined"
                  class="me-1 mb-1"
                  style="cursor: pointer"
                  @click="applyDensityPreset(preset.value)"
                >
                  {{ t(preset.labelKey) }} {{ preset.value }}
                </v-chip>
              </div>
            </v-form>
          </v-card-text>
          <v-card-actions class="pa-4 pt-0">
            <v-spacer />
            <v-btn @click="showDensityDialog = false">{{ t('products.cancel') }}</v-btn>
            <v-btn color="primary" :loading="savingDensity" @click="saveDensity">{{ t('products.save') }}</v-btn>
          </v-card-actions>
        </v-card>
      </v-dialog>

      <!-- 操作按钮 -->
      <div class="pa-4 d-flex flex-column ga-2">
        <v-btn
          color="primary"
          variant="tonal"
          block
          prepend-icon="mdi-call-split"
          :loading="splitting"
          @click="handleSplitToIngredient"
        >
          {{ t('products.splitToIngredient') }}
        </v-btn>
        <v-btn
          color="warning"
          variant="tonal"
          block
          prepend-icon="mdi-merge"
          :disabled="siblingProducts.length === 0"
          @click="showMergeDialog = true"
        >
          {{ t('products.mergeIntoProduct') }}
        </v-btn>
        <v-btn
          color="error"
          variant="tonal"
          block
          prepend-icon="mdi-delete"
          @click="confirmDelete"
        >
          {{ t('products.deleteProduct') }}
        </v-btn>
      </div>
    </template>


    <!-- 添加/编辑价格记录对话框 -->
    <v-dialog v-model="showAddPriceDialog" max-width="500">
      <v-card>
        <v-card-title class="d-flex align-center pa-4">
          <span class="text-h6">{{ editingPriceRecord ? t('products.editPriceRecord') : t('products.addPriceRecord') }}</span>
          <v-spacer />
          <v-btn
            icon="mdi-close"
            variant="text"
            size="small"
            :aria-label="t('common.close')"
            @click="showAddPriceDialog = false"
          />
        </v-card-title>
        <v-card-text>
          <v-form @submit.prevent="savePriceRecord">
            <!-- 商家（置于商品前） -->
            <v-autocomplete
              v-model="priceForm.merchant_id"
              :items="merchants"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('products.merchantOptional')"
              variant="outlined"
              clearable
              class="mb-4"
              @update:model-value="onPriceMerchantChange"
            />

            <!-- 商品名称（带自动完成，与价格记录页编辑对话框同款；可换绑商品） -->
            <v-autocomplete
              v-model="priceSelectedProduct"
              :search="priceProductSearch"
              @update:search="onPriceProductSearchUpdate"
              :items="priceProductSuggestions"
              :loading="priceProductLoading"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('prices.productName')"
              variant="outlined"
              :rules="priceProductIdRules"
              :no-data-text="priceProductSearch ? t('prices.noProductFoundCreate') : t('prices.inputProductSearch')"
              clearable
              auto-select-first
              return-object
              hide-selected
              :custom-filter="() => true"
              class="mb-4"
            >
              <template #item="{ props, item }">
                <v-list-item v-bind="props">
                  <template #subtitle>
                    <span v-if="item.raw.matched_alias" class="text-caption">
                      {{ t('prices.alias', { name: item.raw.matched_alias }) }}
                    </span>
                    <span v-else-if="item.raw.ingredient_name" class="text-caption">
                      {{ item.raw.ingredient_name }}
                    </span>
                  </template>
                </v-list-item>
              </template>
            </v-autocomplete>

            <!-- 价格（币种在价格右侧，显示三字母） -->
            <div class="d-flex align-center ga-2 mb-4">
              <v-text-field
                v-model.number="priceForm.price"
                :label="t('products.priceRequired')"
                variant="outlined"
                type="number"
                step="0.01"
                required
                class="flex-grow-1"
              />
              <v-menu :close-on-content-click="true" location="bottom">
                <template #activator="{ props: menuProps }">
                  <v-btn variant="text" size="x-small" class="pa-0" v-bind="menuProps" :aria-label="t('products.selectCurrency')">{{ priceCurrency }}</v-btn>
                </template>
                <v-list density="compact">
                  <v-list-item
                    v-for="c in priceCurrencies"
                    :key="c.code"
                    :title="`${c.display_name || c.name} ${c.code}`"
                    :active="priceCurrency === c.code"
                    @click="priceCurrency = c.code"
                  />
                </v-list>
              </v-menu>
            </div>

            <v-row dense>
              <v-col cols="6">
                <v-text-field
                  v-model.number="priceForm.quantity"
                  :label="t('products.quantity')"
                  variant="outlined"
                  type="number"
                  required
                />
              </v-col>
              <v-col cols="6">
                <v-select
                  v-model="priceForm.unit"
                  :items="unitOptions"
                  :label="t('products.unit')"
                  variant="outlined"
                  required
                  :hint="t('products.yourDefaultPriceUnit', { unit: priceUnitLabel })"
                  persistent-hint
                />
              </v-col>
            </v-row>

            <!-- 计入支出复选框（对齐价格记录页编辑对话框） -->
            <v-checkbox
              v-model="priceForm.is_purchase"
              :label="t('prices.countExpense')"
              color="primary"
              density="comfortable"
              class="mb-4"
            >
              <template #append>
                <v-tooltip location="top">
                  <template #activator="{ props }">
                    <v-icon v-bind="props" size="small" color="grey">mdi-help-circle</v-icon>
                  </template>
                  <span>{{ t('prices.countExpenseTooltip') }}</span>
                </v-tooltip>
              </template>
            </v-checkbox>

            <!-- 记录时间 -->
            <v-text-field
              v-model="priceForm.recorded_at"
              :label="t('prices.recordedAtOptional')"
              variant="outlined"
              type="datetime-local"
              class="mb-4"
            />

            <!-- 备注 -->
            <v-textarea
              v-model="priceForm.notes"
              :label="t('prices.notesOptional')"
              variant="outlined"
              rows="2"
            />
          </v-form>
        </v-card-text>
        <v-card-actions class="pa-4 pt-0">
          <v-spacer />
          <v-btn @click="showAddPriceDialog = false">{{ t('products.cancel') }}</v-btn>
          <v-btn color="primary" :loading="savingPrice" @click="savePriceRecord">{{ t('products.save') }}</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 确认删除对话框 -->
    <v-dialog v-model="showDeleteDialog" max-width="400">
      <v-card>
        <v-card-title class="text-error">{{ t('products.confirmDelete') }}</v-card-title>
        <v-card-text>
          {{ t('products.deleteProductConfirm', { name: product?.name }) }}
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn @click="showDeleteDialog = false">{{ t('products.cancel') }}</v-btn>
          <v-btn color="error" :loading="deleting" @click="deleteProduct">{{ t('products.deleteProduct') }}</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 拆分为原料 - 重命名对话框 -->
    <v-dialog v-model="showSplitRenameDialog" max-width="400" persistent>
      <v-card>
        <v-card-title class="d-flex align-center pa-4">
          <span class="text-h6">{{ t('products.specifyNewIngredientName') }}</span>
          <v-spacer />
          <v-btn
            icon="mdi-close"
            variant="text"
            size="small"
            :aria-label="t('common.close')"
            @click="showSplitRenameDialog = false"
          />
        </v-card-title>
        <v-card-text>
          <p class="text-body-2 mb-3">{{ splitRenameMessage }}</p>
          <v-text-field
            v-model="splitNewName"
            :label="t('products.newIngredientName')"
            variant="outlined"
            :rules="[v => !!v?.trim() || t('products.inputIngredientName')]"
            @keyup.enter="confirmSplitWithNewName"
          />
        </v-card-text>
        <v-card-actions class="pa-4 pt-0">
          <v-spacer />
          <v-btn @click="showSplitRenameDialog = false">{{ t('products.cancel') }}</v-btn>
          <v-btn color="primary" :loading="splitting" @click="confirmSplitWithNewName">{{ t('products.confirm') }}</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 合并到关联商品 - 对话框 -->
    <v-dialog v-model="showMergeDialog" max-width="500" @update:model-value="onMergeDialogToggle">
      <v-card>
        <v-card-title class="text-warning d-flex align-center pa-4">
          <v-icon start color="warning">mdi-merge</v-icon>
          <span class="text-h6">{{ t('products.mergeIntoProduct') }}</span>
          <v-spacer />
          <v-btn
            icon="mdi-close"
            variant="text"
            size="small"
            :aria-label="t('common.close')"
            @click="showMergeDialog = false"
          />
        </v-card-title>
        <v-card-text>
          <p class="text-body-2 mb-3">
            {{ t('products.mergeDialogPrompt', { name: product?.name }) }}
          </p>

          <!-- 加载中 -->
          <div v-if="loadingSiblings" class="text-center py-4">
            <v-progress-circular indeterminate size="24" />
            <span class="ms-2 text-body-2">{{ t('products.loadingSiblings') }}</span>
          </div>

          <!-- 无关联商品 -->
          <div v-else-if="siblingProducts.length === 0" class="text-center py-4 text-body-2 text-medium-emphasis">
            {{ t('products.noOtherProducts') }}
          </div>

          <!-- 商品列表 -->
          <v-radio-group v-else v-model="selectedMergeTarget" class="mt-0">
            <v-radio
              v-for="sibling in siblingProducts"
              :key="sibling.id"
              :value="sibling"
              class="mb-1"
            >
              <template #label>
                <div class="d-flex align-center ga-2 py-1">
                  <v-icon size="small">mdi-package-variant-closed</v-icon>
                  <span>{{ sibling.name }}</span>
                  <span v-if="sibling.spec_group_name" class="text-caption text-medium-emphasis">({{ sibling.spec_group_name }})</span>
                  <span v-if="sibling.latest_price" class="text-caption text-medium-emphasis">
                    — {{ formatMoney(Number(sibling.latest_price), userCurrency) }}{{ sibling.latest_price_unit ? ' / ' + sibling.latest_price_unit : '' }}
                  </span>
                </div>
              </template>
            </v-radio>
          </v-radio-group>

          <v-divider class="my-2" />

          <ul class="text-body-2 text-medium-emphasis mb-0">
            <li>{{ t('products.migrationRule1') }}</li>
            <li>{{ t('products.migrationRule2') }}</li>
            <li>{{ t('products.migrationRule3') }}</li>
          </ul>
          <p class="text-body-2 mt-2 text-error">{{ t('products.irreversible') }}</p>
        </v-card-text>
        <v-card-actions class="pa-4 pt-0">
          <v-spacer />
          <v-btn @click="showMergeDialog = false">{{ t('products.cancel') }}</v-btn>
          <v-btn
            color="warning"
            :disabled="!selectedMergeTarget"
            :loading="merging"
            @click="doMerge"
          >
            {{ t('products.confirmMerge') }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 创建同组变体：盒马式 普通/有机/霜打菜，一次输入 N 个档名批量建商品 -->
    <v-dialog v-model="showVariantsDialog" max-width="440">
      <v-card>
        <v-card-title class="pa-4">{{ t('products.createVariants') }}</v-card-title>
        <v-card-text>
          <div class="text-body-2 text-medium-emphasis mb-3">
            {{ t('products.createVariantsHint', { name: product?.name || '' }) }}
          </div>
          <v-textarea
            v-model="variantsInput"
            :label="t('products.variantsInputLabel')"
            :placeholder="t('products.variantsInputPlaceholder')"
            rows="4"
            variant="outlined"
          />
          <div class="text-caption text-medium-emphasis">{{ t('products.createVariantsNote') }}</div>
        </v-card-text>
        <v-card-actions class="pa-4 pt-0">
          <v-spacer />
          <v-btn variant="text" @click="showVariantsDialog = false">{{ t('products.cancel') }}</v-btn>
          <v-btn
            color="primary"
            :disabled="!variantNames.length"
            :loading="creatingVariants"
            @click="createVariants"
          >
            {{ t('products.save') }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 提示消息 -->
    <v-snackbar v-model="snackbar.show" :color="snackbar.color" :timeout="3000">
      {{ snackbar.message }}
    </v-snackbar>

    <!-- 快速记录价格对话框 -->
    <QuickPriceRecordDialog
      v-model="showQuickPriceDialog"
      :product-id="product?.id ?? null"
      :product-name="product?.name ?? ''"
      @saved="onQuickPriceSaved"
    />

    <!-- USDA 匹配对话框 -->
    <UsdaMatchDialog v-model="usdaDialog" entity-type="product" :entity-id="productId" @matched="onUsdaMatched" />
  </v-container>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { parseSpecs, stripSpec, lastSpecSuffix, type ParsedSpec } from '@/utils/specParser'
import { sortPackUnitOptions } from '@/utils/unitOptions'
import { useI18n } from 'vue-i18n'
import CalcContextMenu from '@/components/layout/CalcContextMenu.vue'
import { useRoute, useRouter } from 'vue-router'
import { api, LONG_REQUEST_TIMEOUT } from '@/api'
import { getProductMyWeight, setProductMyWeight, deleteProductMyWeight } from '@/api/productWeight'
import { getErrorMessage } from '@/utils/errorHandler'
import { useFavorites } from '@/composables/useFavorites'
import { usePriceProductAutocomplete } from '@/composables/usePriceProductAutocomplete'
import FavoriteButton from '@/components/common/FavoriteButton.vue'
import ProductBarcodesEditor from '@/components/products/ProductBarcodesEditor.vue'
import { lookupBarcode } from '@/utils/barcodeLookup'
import NutritionBasisField from '@/components/nutrition/NutritionBasisField.vue'
import { buildWeightedAsOfDailySeries, shouldLoadFullPriceHistory, toLocalDayKey, type AsOfPricePoint } from '@/utils/priceAsOf'
import PriceTrendChart from '@/components/charts/PriceTrendChart.vue'
import { useMobileDrawerControl } from '@/composables/useMobileDrawer'
import { usePageTitle } from '@/composables/usePageTitle'
import QuickPriceRecordDialog from '@/components/prices/QuickPriceRecordDialog.vue'
import EntityQuantityLinksSection from '@/components/entities/EntityQuantityLinksSection.vue'
import { NUTRITION_LABEL_MAP, ENGLISH_TO_CHINESE_MAP, nutrientLabel } from '@/utils/nutritionLabels'
import {
  CORE_NUTRIENT_KEYS,
  DEFAULT_NUTRIENT_NAMES,
  ENERGY_UNIT_ALIASES,
  LOCAL_UNIT_VALUES,
  NO_STANDARD_VALUES,
} from '@/data/localValues'
import { newNameSuffix } from '@/utils/localDisplay'
import { loadNutritionBasisUnitOptions } from '@/utils/entityUnits'
import {
  DEFAULT_NUTRITION_BASIS,
  buildDefaultNutrientRows,
  formatBasisAmount,
  normalizeBasisAmount,
  normalizeBasisUnit,
  readNutritionBasis,
  type BasisUnitOption,
} from '@/utils/nutritionBasis'
import SparklineBackground from '@/components/charts/SparklineBackground.vue'
import { fetchPricedRegions, loadEntityRegionPrices, buildRegionSeriesFromRecords, type RegionMetaLite, type RegionPriceCard, type RegionSeries } from '@/composables/useRegionPrices'
import { useUserStore } from '@/stores/user'
import UsdaMatchDialog from '@/components/usda/UsdaMatchDialog.vue'
import PendingProposalBanner from '@/components/proposals/PendingProposalBanner.vue'
import { usePendingProposals } from '@/composables/usePendingProposals'
import { formatToLocalDate, formatToLocalDateTimeShort, utcToDatetimeLocalValue } from '@/utils/timezone'
import { useConfirmDialog } from '@/composables/useConfirmDialog'
import { useUserUnits } from '@/composables/useUserUnits'
import { useUserCurrency } from '@/composables/useUserCurrency'
import { formatMoney } from '@/utils/currency'
import PriceWithConvert from '@/components/prices/PriceWithConvert.vue'
import { loadCurrencies } from '@/utils/currency'
import { buildNutrientDefinitions, defaultUnitForNutrientKey, orderNutrientDefsDefaultsFirst } from '@/composables/nutrientDefinitions'
import NutritionLabelScanButton from '@/components/nutrition/NutritionLabelScanButton.vue'
import { coerceNutrientUnit, type NutritionLabelScanResult } from '@/utils/nutritionLabelScan'
import { normalizeRecordToJin } from '@/api/local/business/priceNormalize'
import type { UnitInfo, EntityOverride, DensityInfo } from '@/api/local/business/unitConverter'
import { formatNumber, formatQuantity } from '@/utils/format'
import { useLocaleStore } from '@/stores/locale'

const { ask } = useConfirmDialog()
const userStore = useUserStore()
const { currency: userCurrency } = useUserCurrency()
const localeStore = useLocaleStore()

const usdaDialog = ref(false)
function onUsdaMatched() {
  loadNutritionData()
}

const { isDesktop, toggleSidebar } = useMobileDrawerControl()
const { setDetailTitle } = usePageTitle()
const { t } = useI18n()

interface Product {
  id: number
  name: string
  barcode?: string
  barcodes?: string[]
  spec_group_id?: number | null
  spec_group_name?: string | null
  spec_group_members?: { id: number; name: string; barcodes?: string[] }[]
  image_url?: string
  ingredient_id?: number
  ingredient_name?: string
  tags?: string[]
  aliases?: string[]
  latest_price?: number | string
  latest_price_unit?: string
  latest_price_date?: string
  created_at: string
  updated_at?: string
}

interface PriceRecord {
  id: number
  product_id: number
  product_name: string
  price: number | string
  currency?: string
  exchange_rate?: number | null
  original_quantity: number | string
  original_unit: string
  merchant_name?: string
  recorded_at: string
}

interface Merchant {
  id: number
  name: string
  default_currency?: string | null
  effective_currency?: string | null
}

interface Ingredient {
  id: number
  name: string
  aliases?: string[]
  default_unit?: string
}

const route = useRoute()
const router = useRouter()

const productId = computed(() => Number(route.params.id))

const { ids: favoriteIds, load: loadFavorites, toggle: toggleFavoriteRaw } = useFavorites('product')

const onToggleDetailFavorite = async () => {
  const id = productId.value
  if (!id) return
  const wasFav = favoriteIds.value.has(id)
  try {
    await toggleFavoriteRaw(id)
    showMessage(wasFav ? t('favorites.unfavorited') : t('favorites.favorited'), wasFav ? 'info' : 'success')
  } catch (e: any) {
    showMessage(getErrorMessage(e, wasFav ? t('favorites.unfavoriteFailed') : t('favorites.favoriteFailed')), 'error')
  }
}

const product = ref<Product | null>(null)
const pendingProposal = ref<{ id: number; action: string; payload: Record<string, any> } | null>(null)
// 单位/密度的待审提议（create 类，proposal.entity_id 为 null，按 payload 内的目标实体关联）
const { load: loadPendingProposals, pendingList, getByPayloadEntity: getPendingByPayload } = usePendingProposals()
const pendingUnitProposal = computed(() => getPendingByPayload('entity_unit_override', 'product', productId.value))
const pendingDensityProposal = computed(() => getPendingByPayload('entity_density', 'product', productId.value))

// 待审 create 提议：自定义单位（实体尚未建立，合并到列表显示）
const pendingUnitItems = computed(() => {
  return pendingList.value
    .filter(p => p.entity_type === 'entity_unit_override' &&
                 p.action === 'create' &&
                 p.payload?.entity_type === 'product' &&
                 p.payload?.entity_id === productId.value)
    .map(p => {
      const pl = p.payload || {}
      return {
        id: -Number(p.id),
        entity_type: 'product',
        entity_id: productId.value,
        unit_name: pl.unit_name || '',
        base_unit_id: pl.base_unit_id ?? null,
        conversion_factor: pl.conversion_factor != null ? Number(pl.conversion_factor) : null,
        weight_per_unit: pl.weight_per_unit != null ? Number(pl.weight_per_unit) : null,
        weight_unit_id: pl.weight_unit_id ?? null,
        weight_unit_override_id: pl.weight_unit_override_id ?? null,
        is_default: pl.is_default ?? false,
        source: pl.source ?? null,
        _pending: true,
      } as EntityUnitOverride & { _pending: boolean }
    })
})
const mergedEntityUnits = computed(() => [...entityUnits.value, ...pendingUnitItems.value])

// ---------- 单位对话框：可选的自定义单位（含关联原料的继承项）----------
// 后端语义：商品的自定义单位可以引用**其关联原料**的自定义单位
// （1箱 = 12 盒，盒定义在原料上）；同名时商品自己的那条优先。
// 原料侧没有继承，故 ingredientUnitRows 恒为空数组。
const unitDialogRows = computed(() => dedupeUnitRows(
  mergedEntityUnits.value as UnitRowLike[],
  ingredientUnitRows.value as UnitRowLike[],
))
const unitDialogRowIds = computed(() => new Set(
  unitDialogRows.value.map(row => row.id).filter((id): id is number => typeof id === 'number'),
))
const inheritedUnitRowIds = computed(() => new Set(
  ingredientUnitRows.value
    .map(row => row.id)
    .filter((id): id is number => typeof id === 'number' && !unitDialogRowIds.value.has(id)),
))

// 待审 create 提议：密度（实体尚未建立，无 entityDensity 时显示草稿值）
const pendingDensityItem = computed(() => {
  const p = pendingList.value.find(x =>
    x.entity_type === 'entity_density' &&
    x.action === 'create' &&
    x.payload?.entity_type === 'product' &&
    x.payload?.entity_id === productId.value,
  )
  if (!p) return null
  const pl = p.payload || {}
  return {
    density: pl.density != null ? Number(pl.density) : null,
    temperature: pl.temperature ?? null,
    condition: pl.condition ?? null,
    source: pl.source ?? null,
    confidence: pl.confidence != null ? Number(pl.confidence) : 1,
    _pending: true,
  } as EntityDensity & { _pending: boolean }
})
// 显示用密度：已有 > 草稿
const displayDensity = computed(() => entityDensity.value || pendingDensityItem.value)
const loading = ref(true)
const error = ref<string | null>(null)

// 展示值——如果有待审核的 update 提议，则用提议中的值覆盖原值
const overlaidProductName = computed(() => {
  if (pendingProposal.value?.action === 'update' && pendingProposal.value?.payload?.name) {
    return pendingProposal.value.payload.name
  }
  return product.value?.name || ''
})

const overlaidBarcodes = computed(() => {
  const codes = [...(product.value?.barcodes || [])]
  const pendingCode = pendingProposal.value?.action === 'update'
    ? pendingProposal.value?.payload?.barcode
    : null
  if (pendingCode === null) return codes
  const rest = codes.filter(code => code !== pendingCode)
  return pendingCode ? [pendingCode, ...rest] : rest
})

const overlaidAliases = computed(() => {
  if (pendingProposal.value?.action === 'update' && Array.isArray(pendingProposal.value?.payload?.aliases)) {
    return pendingProposal.value.payload.aliases
  }
  return product.value?.aliases
})

const overlaidTags = computed(() => {
  if (pendingProposal.value?.action === 'update' && Array.isArray(pendingProposal.value?.payload?.tags)) {
    return pendingProposal.value.payload.tags
  }
  return product.value?.tags
})

const overlaidIngredientId = computed(() => {
  if (pendingProposal.value?.action === 'update' && pendingProposal.value?.payload?.ingredient_id !== undefined) {
    return pendingProposal.value.payload.ingredient_id
  }
  return product.value?.ingredient_id
})

const overlaidIngredientName = computed(() => {
  if (pendingProposal.value?.action === 'update' && pendingProposal.value?.payload?.ingredient_id !== undefined) {
    // 尝试从已加载的原料列表中查找名称
    const found = ingredients.value.find((ing: any) => ing.id === pendingProposal.value!.payload.ingredient_id)
    if (found) return found.name
    // 如果找不到（列表未包含该原料），显示原名称，横幅已提示"修改待审核"
  }
  return product.value?.ingredient_name
})

// 按商家分组的最新价格
interface MerchantPrice {
  merchant_id: number
  merchant_name: string
  price: number
  currency?: string
  exchange_rate?: number | null
  unit: string
  recorded_at: string | null
  product_name: string
  is_lowest: boolean
  is_stale?: boolean
}
const merchantPrices = ref<MerchantPrice[]>([])
const merchantPriceUnit = ref<string | null>(null)
const loadingMerchantPrices = ref(false)

// 价格记录相关
const priceRecords = ref<PriceRecord[]>([])
const loadingPrices = ref(false)
const pricePage = ref(1)
const pricePageSize = ref(10)
const priceTotal = ref(0)
const priceTotalPages = computed(() => Math.ceil(priceTotal.value / pricePageSize.value))

// 图表专用数据源（按时间区间累积加载，独立于下方分页列表的 priceRecords）
const chartPriceRecords = ref<PriceRecord[]>([])
// 已请求覆盖到的最早日期：undefined=未请求, null=已全量, Date=已覆盖到该日
const chartEarliestDate = ref<Date | null | undefined>(undefined)
const loadingChartPrices = ref(false)

// 营养数据
const nutritionData = ref<any>(null)
const nutritionPendingProposal = ref<{ id: number; action: string; payload: Record<string, any> } | null>(null)

const pendingItemLabels: Record<string, string> = {
  entity_unit_override: t('products.customUnits'),
  entity_density: t('products.densityInfo'),
  nutrition: t('products.nutrition'),
}

const productPendingFieldLabels: Record<string, string> = {
  name: t('products.name'),
  barcode: t('products.barcode'),
  spec_group_id: t('products.specGroup'),
  ingredient_id: t('products.linkedIngredient'),
  tags: t('products.tags'),
  aliases: t('products.aliases'),
}

const productPendingProposals = computed(() => {
  const proposals = []
  if (pendingProposal.value) {
    proposals.push({ ...pendingProposal.value, entity_type: 'product' })
  }
  if (nutritionPendingProposal.value) {
    proposals.push({ ...nutritionPendingProposal.value, entity_type: 'nutrition' })
  }
  if (pendingUnitProposal.value) proposals.push(pendingUnitProposal.value)
  if (pendingDensityProposal.value) proposals.push(pendingDensityProposal.value)
  return proposals
})
const loadingNutrition = ref(false)

// 商家列表
const merchants = ref<Merchant[]>([])

// 原料列表
const ingredients = ref<Ingredient[]>([])
const loadingIngredients = ref(false)
const ingredientSearch = ref('')
const selectedIngredient = ref<Ingredient | null>(null)

// 对话框状态
const showAddPriceDialog = ref(false)
const showDeleteDialog = ref(false)
const saving = ref(false)
const savingPrice = ref(false)
const deleting = ref(false)

// 拆分为原料
const splitting = ref(false)
const showSplitRenameDialog = ref(false)
const splitNewName = ref('')
const splitRenameMessage = ref('')

// 合并到关联商品
interface SiblingProduct {
  id: number
  name: string
  spec_group_name?: string
  latest_price?: number | string
  latest_price_unit?: string
}
const siblingProducts = ref<SiblingProduct[]>([])
const loadingSiblings = ref(false)
const showMergeDialog = ref(false)
const selectedMergeTarget = ref<SiblingProduct | null>(null)
const merging = ref(false)

// 基本信息内联编辑
const editingBasicInfo = ref(false)
const basicEditForm = ref({
  name: '',
  barcodes: [] as string[],
  spec_group_id: null as number | null,
  ingredient_id: null as number | null,
  spec_amount: null as number | null,
  spec_unit_id: null as number | null,
  spec_package_unit_id: null as number | null,
  tags: [] as string[],
  aliases: [] as string[],
  priceWeight: 50 as number,        // 全局权重（仅管理员可改）
  myWeight: 50 as number,           // 我的覆盖滑块值；myWeightEnabled=false 时不提交
  myWeightEnabled: false as boolean, // 是否启用我的覆盖（false=用全局）
  globalWeightReadOnly: 50 as number, // 详情态展示用
})
const barcodeLookupLoading = ref(false)
const specGroupOptions = ref<{ id: number; name: string }[]>([])

// 规格（净含量/包装量）：数量+标准单位落 products.spec_*；包装单位（袋/包/盒…）
// 不是商品表字段——三元组齐时保存后 upsert 为商品自定义默认单位（1袋=1.2kg），
// 记价默认单位联动与换算链随之生效；散装商品三项留空即可保存。
const specUnitOptions = ref<Array<{ id: number; title: string; name: string; abbr: string }>>([])
const packUnitOptions = ref<Array<{ id: number; title: string; name: string; abbr: string }>>([])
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

/** 单位行匹配：解析器标准名（kg/g/mL/L/斤…）对 name 或 abbreviation 都要能命中
 *  （units 表 name 是「千克/克/升/毫升」，abbreviation 才是 kg/g/L/mL）。 */
function findSpecUnit<T extends { name: string; abbr: string }>(options: T[], canonical: string): T | undefined {
  return options.find(u => u.name === canonical || u.abbr === canonical)
}

const specSuggestions = computed<ParsedSpec[]>(() => {
  if (basicEditForm.value.spec_amount && basicEditForm.value.spec_amount > 0) return []
  return parseSpecs(basicEditForm.value.name).slice(-3).reverse()
})
function adoptSpec(s: ParsedSpec) {
  // 只填「数量 + 标准单位」；包装单位由人在下拉里选（名称里一般不会写「一袋」）
  basicEditForm.value.spec_amount = s.amount
  const row = findSpecUnit(specUnitOptions.value, s.unit)
  if (row) basicEditForm.value.spec_unit_id = row.id
}

/** 编辑态初值：商品「默认单位」自定义行（如 1袋=1.2kg）反推包装单位（仅填空位）。 */
async function loadSpecPackageFromUnits(productId: number) {
  try {
    const units = await api.get(`/entities/product/${productId}/units`)
    const def = (units || []).find((u: any) =>
      u?.is_default && u?.weight_per_unit != null && u?.weight_unit_id != null)
    if (!def) return
    const pack = packUnitOptions.value.find(u => u.name === def.unit_name)
    if (pack && basicEditForm.value.spec_package_unit_id == null) {
      basicEditForm.value.spec_package_unit_id = pack.id
    }
    if (basicEditForm.value.spec_amount == null) {
      basicEditForm.value.spec_amount = Number(def.weight_per_unit)
    }
    if (basicEditForm.value.spec_unit_id == null) {
      basicEditForm.value.spec_unit_id = def.weight_unit_id
    }
  } catch { /* 拉不到就留空 */ }
}

/** 保存后：把规格三元组 upsert 为商品自定义默认单位（同名更新/新建）；三元组不全则不动。 */
async function syncSpecPackageOverride(productId: number) {
  const packRow = packUnitOptions.value.find(u => u.id === basicEditForm.value.spec_package_unit_id)
  const stdRow = specUnitOptions.value.find(u => u.id === basicEditForm.value.spec_unit_id)
  const amount = basicEditForm.value.spec_amount
  if (!packRow || !stdRow || !amount || amount <= 0) return
  try {
    const units = await api.get(`/entities/product/${productId}/units`)
    const existing = (units || []).find((u: any) => u?.unit_name === packRow.name)
    if (existing?.id) {
      await api.put(`/entities/product/${productId}/units/${existing.id}`, {
        weight_per_unit: Number(amount),
        weight_unit_id: stdRow.id,
        weight_unit_override_id: null,
        is_default: true,
      })
    } else {
      await api.post(`/entities/product/${productId}/units`, {
        unit_name: packRow.name,
        weight_per_unit: Number(amount),
        weight_unit_id: stdRow.id,
        is_default: true,
        source: 'manual',
      })
    }
  } catch { /* 同步失败不阻塞商品保存 */ }
}

// ==================== 创建同组变体（普通/有机/霜打菜式批量建档） ====================
// 档名一行一个；名称 = 剥规格基底 + 档名 + 源规格后缀；复制规格、不复制条码/别名；
// 源商品无组时以基底名建组（源商品为初始成员），变体统一挂入。营养走组层填一次。
const showVariantsDialog = ref(false)
const variantsInput = ref('')
const creatingVariants = ref(false)
const variantNames = computed(() =>
  variantsInput.value.split('\n').map(s => s.trim()).filter(Boolean),
)

function openVariantsDialog() {
  variantsInput.value = ''
  showVariantsDialog.value = true
}

async function createVariants() {
  const source = product.value as any
  if (!source || !variantNames.value.length) return
  creatingVariants.value = true
  try {
    let groupId: number | null = source.spec_group_id ?? null
    if (!groupId) {
      const base = stripSpec(source.name) || source.name
      const group = await api.post('/product-spec-groups', {
        name: base,
        ingredient_id: source.ingredient_id,
        initial_product_id: source.id,
      })
      groupId = group.id
    }
    const hasSpec = source.spec_amount != null && source.spec_unit_id != null
    const suffix = lastSpecSuffix(source.name)
    const baseName = stripSpec(source.name) || source.name
    let createdCount = 0
    for (const variant of variantNames.value) {
      const payload: any = {
        name: [baseName, variant].join(' ') + (suffix ? ` ${suffix}` : ''),
        ingredient_id: source.ingredient_id,
      }
      if (hasSpec) {
        payload.spec_amount = Number(source.spec_amount)
        payload.spec_unit_id = source.spec_unit_id
      }
      const created = await api.post('/products/entity', payload)
      if (groupId) {
        await api.put(`/products/entity/${created.id}`, { spec_group_id: groupId })
      }
      createdCount++
    }
    showVariantsDialog.value = false
    showMessage(t('products.variantsCreated', { count: createdCount }), 'success')
    // 刷新详情：组成员 chips 与组名即时可见
    const refreshed = await api.get(`/products/entity/${productId.value}`)
    product.value = refreshed
  } catch (e: any) {
    showMessage(getErrorMessage(e, t('products.saveProductFailed')), 'error')
  } finally {
    creatingVariants.value = false
  }
}

async function loadSpecGroups() {
  const ingredientId = basicEditForm.value.ingredient_id
  if (!ingredientId) {
    specGroupOptions.value = []
    return
  }
  try {
    const rows = await api.get('/product-spec-groups', { params: { ingredient_id: ingredientId } })
    specGroupOptions.value = (rows || []).map((row: any) => ({ id: row.id, name: row.name }))
  } catch {
    specGroupOptions.value = []
  }
}

async function handleBarcodeLookup(code: string) {
  const barcode = (code || '').trim()
  if (!barcode) return
  barcodeLookupLoading.value = true
  try {
    const result = await lookupBarcode(barcode)
    if (result.found) {
      if (!basicEditForm.value.name.trim()) {
        const brand = (result.product.brand || '').trim()
        const name = (result.product.name || '').trim()
        basicEditForm.value.name = brand && name && !name.includes(brand) ? `${brand} ${name}` : name
      }
      showMessage(t('products.barcodeFilled'), 'success')
    } else {
      showMessage(result.errors[0] || t('products.noBarcodeProductInfo'), 'info')
    }
  } finally {
    barcodeLookupLoading.value = false
  }
}

// 营养成分内联编辑
const editingNutrition = ref(false)
const savingNutrition = ref(false)

// 营养素定义：key 匹配后端 all_nutrients 的英文键名（能量行跟随用户能量单位偏好）
const { energyUnit, priceUnitName, priceUnitLabel, massUnitLabel, convertFromJin, massJinNote } = useUserUnits()
const NUTRIENT_DEFINITIONS = computed(() => buildNutrientDefinitions(energyUnit.value))

// 营养素同义键映射：将别名 key 映射到标准 key，避免编辑时重复
const NUTRIENT_PARENT_MAP: Record<string, string> = {
  // energy 已是标准键名，无需同义映射
}

// IU ↔ 质量换算系数
const IU_TO_MASS: Record<string, { factor: number, unit: string }> = {
  'vitamin_a_rae': { factor: 0.3, unit: 'μg' },
  'vitamin_d': { factor: 0.025, unit: 'μg' },
  'vitamin_e': { factor: 0.67, unit: 'mg' },
}

const MASS_TO_GRAMS: Record<string, number> = {
  'g': 1,
  'mg': 0.001,
  'μg': 0.000001,
}

// 换算系数 = 1 个单位折合多少 kcal（1 kcal = 4.184 kJ）。此前写成 kcal:1 / kJ:4.184，
// 与下方「value * F[from] / F[to]」的算法方向相反：切换单位时 kJ→kcal 会乘 4.184。
const ENERGY_FACTORS: Record<string, number> = {
  'kcal': 1,
  'kJ': 1 / 4.184,
}

// 查找营养素定义
const findNutrientDef = (key: string) => {
  const def = NUTRIENT_DEFINITIONS.value.find(n => n.key === key)
  if (def) return def
  return buildDynamicDef(key)
}

const buildDynamicDef = (key: string) => {
  const zhName = ENGLISH_TO_CHINESE_MAP[key]
  if (zhName) {
    const label = zhName
    const isEnergy = key.startsWith('energy_') || key === 'energy'
    const isIUvitamin = /^vitamin_(a|d|e)/.test(key)
    // 默认单位与静态定义表同口径：能量随偏好、宏量营养素 g，其余 mg
    const units = isEnergy ? ['kcal', 'kJ'] : isIUvitamin ? ['mg', 'μg', 'IU'] : ['mg', 'g', 'μg']
    const defaultUnit = isEnergy ? 'kcal' : defaultUnitForNutrientKey(key)
    return { key, label, units, defaultUnit }
  }
  const allNutrients = nutritionData.value?.nutrition?.all_nutrients
  if (!allNutrients) return undefined
  const data: any = allNutrients[key]
  if (!data || typeof data !== 'object') return undefined
  const rawUnit = (data.unit || 'g').toLowerCase()
  const label = key
  const isMassUnit = (u: string) => ['g', 'gram', 'grams', 'mg', 'milligram', 'milligrams', 'μg', 'mcg', 'ug', 'microgram', 'micrograms'].includes(u)
  const isEnergyUnit = (u: string) => ['kcal', 'kj', 'calorie', 'calories', 'kilocalorie', 'kilocalories', ...ENERGY_UNIT_ALIASES].includes(u)
  const units = isEnergyUnit(rawUnit) ? ['kcal', 'kJ'] : isMassUnit(rawUnit) ? ['g', 'mg', 'μg'] : [rawUnit]
  return { key, label, units, defaultUnit: rawUnit }
}

const getAllNutrientDefs = () => {
  const defs = [...NUTRIENT_DEFINITIONS.value]
  const existingKeys = new Set(NUTRIENT_DEFINITIONS.value.map(d => d.key))
  for (const key of Object.keys(ENGLISH_TO_CHINESE_MAP)) {
    if (existingKeys.has(key)) continue
    const parentKey = NUTRIENT_PARENT_MAP[key]
    if (parentKey && existingKeys.has(parentKey)) continue
    const def = buildDynamicDef(key)
    if (def) { defs.push(def); existingKeys.add(key) }
  }
  const allNutrients = nutritionData.value?.nutrition?.all_nutrients
  if (allNutrients) {
    for (const key of Object.keys(allNutrients)) {
      if (existingKeys.has(key)) continue
      const data = allNutrients[key]
      const canonicalKey = data?.original_key || data?.key
      if (canonicalKey && canonicalKey !== key && existingKeys.has(canonicalKey)) continue
      const def = buildDynamicDef(key)
      if (def) { defs.push(def); existingKeys.add(key) }
    }
  }
  return defs
}

// 单位换算
const convertUnit = (value: number, fromUnit: string, toUnit: string, nutrientKey: string): number => {
  if (fromUnit === toUnit || value === 0) return value
  if (ENERGY_FACTORS[fromUnit] && ENERGY_FACTORS[toUnit]) {
    const inKcal = value * ENERGY_FACTORS[fromUnit]
    return inKcal / ENERGY_FACTORS[toUnit]
  }
  if (MASS_TO_GRAMS[fromUnit] && MASS_TO_GRAMS[toUnit]) {
    const inGrams = value * MASS_TO_GRAMS[fromUnit]
    return inGrams / MASS_TO_GRAMS[toUnit]
  }
  const iuInfo = IU_TO_MASS[nutrientKey]
  if (iuInfo) {
    if (fromUnit === 'IU' && MASS_TO_GRAMS[toUnit]) {
      const massInBase = value * iuInfo.factor
      const inGrams = massInBase * (MASS_TO_GRAMS[iuInfo.unit] || 1)
      return inGrams / (MASS_TO_GRAMS[toUnit] || 1)
    }
    if (toUnit === 'IU' && MASS_TO_GRAMS[fromUnit]) {
      const inGrams = value * (MASS_TO_GRAMS[fromUnit] || 1)
      const inBaseUnit = inGrams / (MASS_TO_GRAMS[iuInfo.unit] || 1)
      return inBaseUnit / iuInfo.factor
    }
  }
  return value
}

// 营养编辑条目
interface NutritionEditItem {
  key: string
  name: string
  value: number | null
  unit: string
  units: string[]
}
const nutritionEditItems = ref<NutritionEditItem[]>([])

// 营养基准（「每 X 单位」）：编辑时按已有的基准预填，缺省 100 g。
// 单位候选含本商品可折算的自定义单位（商品自身 + 继承原料）。
const nutritionBasis = ref({ ...DEFAULT_NUTRITION_BASIS })
const nutritionBasisOptions = ref<BasisUnitOption[]>([])
// 进入编辑时该商品是否已有自定义营养：决定「清空后保存」是清除覆盖还是不发请求
const nutritionHadData = ref(false)

const nutritionBasisLabel = computed(() =>
  t('products.perBasis', {
    amount: formatBasisAmount(nutritionBasis.value.amount),
    unit: normalizeBasisUnit(nutritionBasis.value.unit),
  }),
)

/** 拉取基准单位候选（含自定义单位）；失败时组件内仍有 g/mL 兜底。 */
const loadNutritionBasisOptions = async () => {
  try {
    nutritionBasisOptions.value = await loadNutritionBasisUnitOptions(
      'product',
      productId.value,
      product.value?.ingredient_id ?? null,
    )
  } catch {
    nutritionBasisOptions.value = []
  }
}

const getNutrientOptionsForRow = (currentKey: string) => {
  const usedKeys = new Set(
    nutritionEditItems.value
      .filter(i => i.key !== currentKey)
      .map(i => i.key)
  )
  return orderNutrientDefsDefaultsFirst(getAllNutrientDefs()).filter(n => !usedKeys.has(n.key))
}

const priceForm = ref({
  price: 0,
  quantity: 1,
  unit: priceUnitName.value,
  merchant_id: null as number | null,
  notes: '' as string | null,
  recorded_at: '',
  is_purchase: true
})

// 编辑价格对话框的商品自动完成（与价格记录页编辑对话框同款，可换绑商品）
const {
  productSearch: priceProductSearch,
  productSuggestions: priceProductSuggestions,
  productLoading: priceProductLoading,
  selectedProduct: priceSelectedProduct,
  onProductSearchUpdate: onPriceProductSearchUpdate,
  selectProduct: selectPriceProduct,
  resetProduct: resetPriceProduct
} = usePriceProductAutocomplete()

const priceProductIdRules = [
  (v: number | null) => !!v || t('prices.chooseOrInputProduct')
]

// 价格对话框币种（对齐 QuickPriceRecordDialog / PriceRecordForm）
const priceCurrencies = ref<any[]>([])
const priceCurrency = ref<string>('CNY')

const applyPriceCurrency = (code: string) => {
  priceCurrency.value = code || 'CNY'
}

// 商家变化时联动币种（商家默认币种优先）
const onPriceMerchantChange = (val: number | null) => {
  const m = merchants.value.find((x) => x.id === val)
  applyPriceCurrency(m?.default_currency || m?.effective_currency || 'CNY')
}

// 正在编辑的价格记录
const editingPriceRecord = ref<PriceRecord | null>(null)

// 打开添加价格记录对话框时，自动填充默认单位
const openAddPriceDialog = () => {
  editingPriceRecord.value = null
  // 如果原料有默认单位，使用默认单位；否则使用 'g'
  priceForm.value = {
    price: 0,
    quantity: 1,
    unit: priceUnitName.value,
    merchant_id: null,
    notes: '',
    recorded_at: '',
    is_purchase: true
  }
  // 商品预填为当前商品（可搜索换绑，对齐价格记录页编辑对话框）
  selectPriceProduct(
    product.value
      ? { id: productId.value, name: product.value.name || '' }
      : null
  )
  void applyPriceCurrency('CNY')
  showAddPriceDialog.value = true
}

// 打开编辑价格记录对话框
const openEditPriceDialog = (record: PriceRecord) => {
  editingPriceRecord.value = record
  priceForm.value = {
    price: Number(record.price),
    quantity: Number(record.original_quantity),
    unit: record.original_unit || priceUnitName.value,
    merchant_id: (record as any).merchant_id || null,
    notes: record.notes || '',
    recorded_at: record.recorded_at
      ? utcToDatetimeLocalValue(record.recorded_at)
      : '',
    is_purchase: (record as any).record_type !== 'price'
  }
  selectPriceProduct(
    record.product_id
      ? { id: record.product_id, name: record.product_name || '' }
      : null
  )
  void applyPriceCurrency(record.currency || 'CNY')
  showAddPriceDialog.value = true
}

// 自定义单位相关
import type { EntityUnitOverride, EntityDensity, UnmappedUnitItem } from '@/types'
import { dedupeUnitRows, formatUnitOptionLabel, normalizeWeightPerUnitForEdit, type UnitRowLike } from '@/utils/entityUnits'
import { overrideAmounts } from '@/utils/unitFactor'
import { withoutShadowedGlobals } from '@/utils/unitOptions'
import { reconcileUnitsAfterIngredientChange } from '@/utils/entityDrafts'
const entityUnits = ref<EntityUnitOverride[]>([])
// 关联原料的自定义单位：商品单位的嵌套引用可以指向它们（1箱 = 12 盒）
const ingredientUnitRows = ref<EntityUnitOverride[]>([])
const unmappedUnits = ref<UnmappedUnitItem[]>([])
const entityDensity = ref<EntityDensity | null>(null)
const loadingUnits = ref(false)
// 价格趋势归一化所需的辅助数据：单位表、实体单位覆盖（按 ingredient）、密度
const priceUnits = ref<UnitInfo[]>([])
const priceOverrides = ref<EntityOverride[]>([])
const priceDensities = ref<DensityInfo[]>([])
// 关联原料自定义单位请求去重：单位对话框（继承选项）与价格归一化都要这份数据
const ingredientUnitsRequestCache = new Map<number, Promise<EntityUnitOverride[]>>()
const ingredientUnitsRequest = (ingredientId: number): Promise<EntityUnitOverride[]> => {
  const cached = ingredientUnitsRequestCache.get(ingredientId)
  if (cached) return cached
  const request = api
    .get(`/entities/ingredient/${ingredientId}/units`)
    .then((res: any) => (Array.isArray(res) ? res : (res?.items || [])) as EntityUnitOverride[])
    .catch(() => [] as EntityUnitOverride[])
  ingredientUnitsRequestCache.set(ingredientId, request)
  return request
}
const loadPriceNormalizeData = async () => {
  try {
    const [u, ov, ingDensity] = await Promise.all([
      api.get('/units/', { params: { limit: 500 } }),
      // 覆盖表按 ingredient 维护；商品页用其 ingredient_id 查找
      product.value?.ingredient_id
        ? ingredientUnitsRequest(product.value.ingredient_id)
        : Promise.resolve([]),
      // 体积覆盖折算展示用：商品无自身密度时后端回退关联原料密度
      product.value?.ingredient_id
        ? api.get(`/entities/ingredient/${product.value.ingredient_id}/density`).catch(() => [])
        : Promise.resolve([]),
    ])
    const uArr: any[] = Array.isArray(u) ? u : (u?.items || [])
    priceUnits.value = uArr.map((x: any) => ({
      id: x.id, unit_type: x.unit_type, si_factor: x.si_factor, abbreviation: x.abbreviation, name: x.name,
    }))
    const ovArr: any[] = Array.isArray(ov) ? ov : (ov?.items || ov || [])
    priceOverrides.value = ovArr.map((x: any) => ({
      id: x.id ?? null,
      unit_name: x.unit_name ?? null,
      entity_type: x.entity_type || 'ingredient',
      entity_id: x.entity_id ?? product.value?.ingredient_id ?? 0,
      base_unit_id: x.base_unit_id ?? null,
      conversion_factor: x.conversion_factor ?? null,
      weight_per_unit: x.weight_per_unit ?? null,
      weight_unit_id: x.weight_unit_id ?? null,
      weight_unit_name: x.weight_unit_name,
      weight_unit_override_id: x.weight_unit_override_id ?? null,
    }))
    const dArr: any[] = Array.isArray(ingDensity) ? ingDensity : []
    ingredientDensity.value = dArr.length > 0 && dArr[0]?.density != null ? Number(dArr[0].density) : null
  } catch (e) {
    console.error('Failed to load normalized prices', e)
  }
}
const showUnitDialog = ref(false)
const showDensityDialog = ref(false)
const savingUnit = ref(false)
const savingDensity = ref(false)
const unitForm = ref<{
  id: number | null
  unit_name: string
  weight_per_unit: number | null
  is_default: boolean
  weight_unit: string
  weight_unit_id: number | null
  weight_unit_override_id: number | null
}>({
  id: null,
  unit_name: '',
  weight_per_unit: null,
  is_default: false,
  weight_unit: '',
  weight_unit_id: null,
  weight_unit_override_id: null
})
// 量类型不再手选：跟随所选的「单位」——全局质量/体积单位用它的 unit_type，
// 自定义单位用它链上叶子单位的类型（含关联原料的继承单位），未选按克（质量）。
// 「个」「盒」这类计数单位本来就不属于质量或体积，让用户先选类型是多余的。
const unitWeightKind = computed<'mass' | 'volume'>(() => {
  const overrideId = unitForm.value.weight_unit_override_id
  if (overrideId != null) {
    return resolveWeightChain(overrideId)?.leafType === 'volume' ? 'volume' : 'mass'
  }
  const unitId = unitForm.value.weight_unit_id
  if (unitId != null) {
    return weightUnitTypeById.value.get(unitId) === 'volume' ? 'volume' : 'mass'
  }
  return 'mass'
})
const densityForm = ref<{
  id: number | null
  density: number | null
  temperature: number | null
  source: string | null
}>({
  id: null,
  density: null,
  temperature: null,
  source: null
})
const densityInputUnit = ref<string>('g/cm3') // 输入单位，默认 g/cm³
const densityDisplayUnit = ref<string>('g/cm3') // 显示单位，默认 g/cm³

const densityInputUnitLabel = computed(() => densityInputUnit.value === 'g/cm3' ? 'g/cm³' : 'kg/m³')

// 显示密度值（根据选中的显示单位换算）——基于 displayDensity（含待审草稿）
const displayDensityValue = computed(() => {
  if (!displayDensity.value || displayDensity.value.density === null || displayDensity.value.density === undefined) return ''
  const val = Number(displayDensity.value.density)
  if (isNaN(val)) return ''
  if (densityDisplayUnit.value === 'g/cm3') {
    return formatNumber(val / 1000, localeStore.effectiveFormatLocale, { maximumFractionDigits: 4 })
  }
  return formatNumber(val, localeStore.effectiveFormatLocale, { maximumFractionDigits: 1 })
})

// 切换显示单位
const toggleDisplayDensityUnit = () => {
  densityDisplayUnit.value = densityDisplayUnit.value === 'g/cm3' ? 'kg/m3' : 'g/cm3'
}

// 输入单位切换时自动转换当前值
watch(densityInputUnit, (newUnit, oldUnit) => {
  if (densityForm.value.density !== null && densityForm.value.density !== undefined && oldUnit && newUnit !== oldUnit) {
    if (oldUnit === 'g/cm3' && newUnit === 'kg/m3') {
      densityForm.value.density = densityForm.value.density * 1000
    } else if (oldUnit === 'kg/m3' && newUnit === 'g/cm3') {
      densityForm.value.density = densityForm.value.density / 1000
    }
  }
})

// 加载自定义单位
//
// 商品单位对话框还要能选「关联原料的自定义单位」（继承），后端也是这么校验的，
// 所以这里顺带取一次原料单位行；与 loadPriceNormalizeData 对同一接口的请求
// 通过 ingredientUnitsRequest 去重，避免同一份数据请求两次。
const loadEntityUnits = async () => {
  loadingUnits.value = true
  try {
    const response = await api.get(`/entities/product/${productId.value}/units`)
    entityUnits.value = response.items || response || []
  } catch (e) {
    console.error('Failed to load custom units', e)
    entityUnits.value = []
  } finally {
    loadingUnits.value = false
  }
  const ingredientId = product.value?.ingredient_id ?? null
  ingredientUnitRows.value = ingredientId
    ? await ingredientUnitsRequest(ingredientId)
    : []
}

// 加载密度（API 返回列表，取第一项）
const loadDensity = async () => {
  try {
    const response = await api.get(`/entities/product/${productId.value}/density`)
    if (Array.isArray(response) && response.length > 0) {
      const d = response[0]
      // 后端 density 是 Decimal，JSON 序列化为 string，转 number 供显示/换算
      if (d && d.density !== null && d.density !== undefined) {
        d.density = Number(d.density)
      }
      entityDensity.value = d
    } else {
      entityDensity.value = null
    }
  } catch (e) {
    entityDensity.value = null
  }
}

// ---------- 每单位量类型（质量 g / 体积 mL）----------
// 关联原料密度（kg/m³）：商品无自身密度时后端折算回退链用它
const ingredientDensity = ref<number | null>(null)
// 生效密度（kg/m³）：自身密度 > 关联原料密度 > 水密度（与后端 get_density 链一致）
const effectiveDensityKgM3 = computed(() => {
  const own = displayDensity.value?.density
  if (own != null) return Number(own)
  return ingredientDensity.value
})
const weightUnitTypeById = ref<Map<number, string>>(new Map())
const weightUnitIds = ref<{ mass: number | null; volume: number | null }>({ mass: null, volume: null })
const globalWeightUnits = ref<UnitInfo[]>([])
const loadGlobalUnits = async () => {
  if (globalWeightUnits.value.length > 0) return
  try {
    // limit 放大到 500：单位下拉要列出**全部启用单位**（与移动端/价格页同口径，
    // 否则会出现「web 13 条、移动端 54 条」这种同页不同量的差异）
    const res = await api.get('/units/', { params: { limit: 500 } })
    const arr: any[] = Array.isArray(res) ? res : (res?.items || [])
    globalWeightUnits.value = arr
    const map = new Map<number, string>()
    arr.forEach((x: any) => map.set(x.id, x.unit_type))
    weightUnitTypeById.value = map
    const g = arr.find((x: any) => x.unit_type === 'mass' && x.abbreviation === 'g')
    const ml = arr.find((x: any) => x.unit_type === 'volume' && x.abbreviation === 'mL')
    weightUnitIds.value = { mass: g?.id ?? null, volume: ml?.id ?? null }
  } catch (e) {
    console.error('Failed to load units for weight kind', e)
  }
}
const ensureWeightUnits = loadGlobalUnits

// ---------- 嵌套自定义单位（1箱 = 12 盒，盒 = 220 mL）----------
const MAX_WEIGHT_UNIT_DEPTH = 8

// 解析范围：本商品的自定义单位 + 关联原料的自定义单位（继承引用要能解析到）
const resolveRow = (id: number) => unitDialogRows.value.find(u => u.id === id)

// 跟随 weight_unit_override_id 链解析「叶子单位」；visited 防环，depth 兜底
const resolveWeightChain = (startId: number | null | undefined, chain: string[] = [], depth = 0): { leafId: number | null; leafName: string | null; leafType: string | null } | null => {
  if (depth > MAX_WEIGHT_UNIT_DEPTH) return null
  const id = startId ?? null
  if (id == null) return { leafId: null, leafName: null, leafType: 'mass' }
  const row = resolveRow(id)
  if (!row) return null
  if (chain.includes(row.unit_name)) return null
  if (row.weight_unit_override_id != null) {
    return resolveWeightChain(row.weight_unit_override_id, [...chain, row.unit_name], depth + 1)
  }
  if (row.weight_unit_id != null) {
    return {
      leafId: row.weight_unit_id,
      leafName: row.unit_name,
      leafType: weightUnitTypeById.value.get(row.weight_unit_id) ?? 'mass',
    }
  }
  return { leafId: null, leafName: row.unit_name, leafType: 'mass' }
}
const hasWeightLeaf = (u: EntityUnitOverride) =>
  u.weight_per_unit != null || u.weight_unit_override_id != null
const hasVolumeLeaf = (u: EntityUnitOverride) =>
  hasWeightLeaf(u) && resolveWeightChain(u.id)?.leafType === 'volume'

// 把一条覆盖行折算成 g / mL。
// si_factor 的语义（质量→kg、体积→L）与全部换算规则集中在 @/utils/unitFactor，
// 并有单测覆盖：曾经这里直接乘 si_factor，导致「1 个 = 200 g」显示成「0.2 g」。
const globalUnitsById = computed(() => new Map(globalWeightUnits.value.map(u => [u.id, u])))
/** 全局单位 id → 展示标签（`名称 (缩写)`），找不到时退回 `#id`。 */
const globalUnitLabelOf = (unitId: number): string => {
  const row: any = globalUnitsById.value.get(Number(unitId))
  if (!row) return `#${unitId}`
  const name = String(row.name ?? '')
  const abbreviation = String(row.abbreviation ?? '')
  return abbreviation && abbreviation !== name ? `${name} (${abbreviation})` : name
}
const unitRowsById = computed(() => new Map(unitDialogRows.value.map(u => [u.id, u])))
const rowAmounts = (row: EntityUnitOverride) =>
  overrideAmounts(row, unitRowsById.value, globalUnitsById.value, effectiveDensityKgM3.value ?? 1000)

const overrideWeightDisplay = (u: EntityUnitOverride): string => {
  if (!hasWeightLeaf(u)) return ''
  const factor = u.conversion_factor != null ? Number(u.conversion_factor) : 1
  const amount = u.weight_per_unit != null
    ? formatQuantity(u.weight_per_unit, localeStore.effectiveFormatLocale)
    : ''
  const chain = resolveWeightChain(u.id)
  const amounts = rowAmounts(u)
  // 引用另一条自定义单位时的显示名（原料的继承单位要标注来源）
  const refDisplay = (refId: number): string => {
    const refUnit = resolveRow(refId)
    if (!refUnit) return `#${refId}`
    const suffix = inheritedUnitRowIds.value.has(refUnit.id)
      ? t('products.unitInheritedUnitSuffix')
      : t('products.unitCustomUnitSuffix')
    return `${refUnit.unit_name}${suffix}`
  }
  const head = `1${u.unit_name} = `
  if (u.weight_unit_override_id != null) {
    // 这里的「量」是引用单位的个数（如 12 盒），不是克/毫升，所以单位名要写引用单位。
    // 旧数据换算系数 ≠ 1：继续按「系数 × 个数 × 引用单位」显示，不丢乘数。
    const amountText = factor !== 1
      ? `${formatNumber(factor, localeStore.effectiveFormatLocale, { maximumFractionDigits: 6 })} × ${amount || '1'} ${refDisplay(u.weight_unit_override_id)}`
      : `${amount || '1'} ${refDisplay(u.weight_unit_override_id)}`
    if (chain?.leafType === 'volume' && amounts?.grams != null) {
      return `${head}${amountText}${t('products.unitChainVolumeDisplay', {
        grams: formatNumber(amounts.grams, localeStore.effectiveFormatLocale, { maximumFractionDigits: 1 }),
      })}`
    }
    return `${head}${amountText}`
  }
  if (amounts == null) {
    // 无法折算（引用计数单位「颗」、引用断裂、缺 si_factor 等）：显示**真正引用的
    // 单位名**，不要臆估成克 —— 否则用户看到「1箱 = 12 g」以为单位被改成了 g
    const globalRow = u.weight_unit_id != null
      ? globalUnitsById.value.get(Number(u.weight_unit_id))
      : null
    const label = globalRow
      ? (globalRow.abbreviation && globalRow.abbreviation !== globalRow.name
          ? `${globalRow.name} (${globalRow.abbreviation})`
          : String(globalRow.name ?? ''))
      : (chain?.leafType === 'volume' ? 'mL' : 'g')
    return `${head}${amount} ${label}`.trim()
  }
  if (amounts.milliliters != null) {
    return `${head}${t('products.unitVolumeDisplay', {
      volume: formatQuantity(amounts.milliliters, localeStore.effectiveFormatLocale),
      grams: formatNumber(amounts.grams, localeStore.effectiveFormatLocale, { maximumFractionDigits: 1 }),
    })}`
  }
  return `${head}${formatQuantity(amounts.grams, localeStore.effectiveFormatLocale)} g`
}

// 单位对话框：体积语义下的密度折算提示
const volumePreviewText = computed(() => {
  if (unitWeightKind.value !== 'volume') return ''
  const wpu = unitForm.value.weight_per_unit
  if (!wpu || Number(wpu) <= 0) return t('products.volumeDensityHintEmpty')
  const d = effectiveDensityKgM3.value ?? 1000
  // 量与所选的「单位」有关：全局单位 si_factor 是 L 基准（mL=0.001、L=1），
  // 自定义单位取它链上叶子单位的 si_factor。克数 = 量 × si(L) × 密度(kg/m³)。
  const leafSi = (() => {
    const overrideId = unitForm.value.weight_unit_override_id
    const unitId = overrideId != null
      ? resolveWeightChain(overrideId)?.leafId ?? null
      : unitForm.value.weight_unit_id
    if (unitId == null) return 1
    const si = Number(globalWeightUnits.value.find(u => u.id === unitId)?.si_factor)
    return isFinite(si) && si !== 0 ? si : 1
  })()
  const grams = Number(wpu) * leafSi * d
  return t('products.volumeDensityHint', {
    density: formatNumber(d / 1000, localeStore.effectiveFormatLocale, { maximumFractionDigits: 3 }),
    grams: formatNumber(grams, localeStore.effectiveFormatLocale, { maximumFractionDigits: 1 }),
  })
})

// 单位选择：'u:<unit_id>' 全局单位 / 'o:<override_id>' 自定义单位（本商品或关联原料）/ '' 默认 g
const unitSelectLabel = (unit: UnitInfo) => {
  const name = unit.name || unit.abbreviation || ''
  if (unit.abbreviation && unit.abbreviation !== name) return `${name} (${unit.abbreviation})`
  return name
}
// 环检测：沿 weight_unit_override_id 链回溯，看候选单位是否能到达 targetId。
// 链在 unitDialogRows（本商品 + 关联原料）里查，因此「商品的箱引用原料的盒、
// 原料的盒又引用商品的箱」这类跨实体环也会被拦住（深度上限 8）。
const unitChainReaches = (candidateId: number, targetId: number | null): boolean => {
  if (targetId == null) return false
  let cursor: number | null = candidateId
  const visited = new Set<number>()
  for (let depth = 0; depth <= MAX_WEIGHT_UNIT_DEPTH; depth += 1) {
    if (cursor == null || visited.has(cursor)) return false
    if (cursor === targetId) return true
    visited.add(cursor)
    const row = resolveRow(cursor)
    if (!row || row.weight_unit_override_id == null) return false
    cursor = row.weight_unit_override_id
  }
  return false
}
const unitWeightUnitOptions = computed(() => {
  // 单位下拉列出**全部启用单位**（计数单位「个/颗/盒」也能作为嵌套引用，
  // 与移动端、新增商品对话框同口径）；只把与实体自定义单位同名的全局项藏掉
  const globals = withoutShadowedGlobals(
    globalWeightUnits.value,
    unitDialogRows.value,
  )
  const options: { title: string; value: string }[] = globals.map(u => ({
    title: unitSelectLabel(u),
    value: `u:${u.id}`,
  }))
  const currentId = unitForm.value.id
  // 候选 = 本商品自定义单位 + 关联原料自定义单位（继承；同名时商品自己的那条已在
  // unitDialogRows 去重时胜出，这里不会再出现重复项）
  const custom = unitDialogRows.value.filter(u =>
    !(u as any)._pending &&
    u.id !== currentId &&
    !unitChainReaches(u.id, currentId),
  )
  for (const u of custom) {
    const suffix = inheritedUnitRowIds.value.has(u.id)
      ? t('products.unitInheritedUnitSuffix')
      : t('products.unitCustomUnitSuffix')
    options.push({ title: formatUnitOptionLabel(u.unit_name, u.id, suffix), value: `o:${u.id}` })
  }
  if (currentId != null) {
    const wuId = unitForm.value.weight_unit_id
    if (wuId != null && !options.some(o => o.value === `u:${wuId}`)) {
      options.push({ title: globalUnitLabelOf(wuId), value: `u:${wuId}` })
    }
    const ovId = unitForm.value.weight_unit_override_id
    if (ovId != null && !options.some(o => o.value === `o:${ovId}`)) {
      const row = resolveRow(ovId)
      const suffix = row && inheritedUnitRowIds.value.has(row.id)
        ? t('products.unitInheritedUnitSuffix')
        : t('products.unitCustomUnitSuffix')
      options.push({ title: formatUnitOptionLabel(row?.unit_name, ovId, suffix), value: `o:${ovId}` })
    }
  }
  return options
})
const applyWeightUnitSelection = (value: unknown) => {
  const raw = value == null ? '' : String(value)
  unitForm.value.weight_unit_id = raw.startsWith('u:') ? Number(raw.slice(2)) : null
  unitForm.value.weight_unit_override_id = raw.startsWith('o:') ? Number(raw.slice(2)) : null
  // 量类型（质量/体积）由 unitWeightKind 按所选单位自动推导，无需在此记录
}

watch(() => unitForm.value.weight_unit, (value) => {
  applyWeightUnitSelection(value)
})

// 常见液体密度预设（g/cm³），点击填入当前输入单位
const densityPresets = [
  { labelKey: 'products.presetWater', value: 1.0 },
  { labelKey: 'products.presetMilk', value: 1.03 },
  { labelKey: 'products.presetCookingOil', value: 0.92 },
  { labelKey: 'products.presetSoySauce', value: 1.15 },
  { labelKey: 'products.presetHoney', value: 1.42 },
]
const applyDensityPreset = (value: number) => {
  densityForm.value.density = densityInputUnit.value === 'g/cm3' ? value : value * 1000
}

// 打开单位对话框（支持传入 EntityUnitOverride 或 unit_name 字符串）
const openUnitDialog = async (unit?: EntityUnitOverride | string) => {
  await ensureWeightUnits()
  if (!unit) {
    unitForm.value = {
      id: null,
      unit_name: '',
      weight_per_unit: null,
      is_default: false,
      weight_unit: weightUnitIds.value.mass != null ? `u:${weightUnitIds.value.mass}` : '',
      weight_unit_id: weightUnitIds.value.mass,
      weight_unit_override_id: null,
    }
  } else if (typeof unit === 'string') {
    // 未映射单位快速添加：默认按「1 单位 = 100 g」
    unitForm.value = {
      id: null,
      unit_name: unit,
      weight_per_unit: 100,
      is_default: false,
      weight_unit: weightUnitIds.value.mass != null ? `u:${weightUnitIds.value.mass}` : '',
      weight_unit_id: weightUnitIds.value.mass,
      weight_unit_override_id: null,
    }
  } else {
    const overrideRef = unit.weight_unit_override_id ?? null
    const globalRef = overrideRef == null ? (unit.weight_unit_id ?? null) : null
    unitForm.value = {
      id: unit.id,
      unit_name: unit.unit_name,
      // 旧行 factor ≠ 1 时把系数折进「量」，避免保存（固定发 factor=1）丢重量
      weight_per_unit: normalizeWeightPerUnitForEdit(unit),
      is_default: unit.is_default,
      weight_unit: overrideRef != null ? `o:${overrideRef}` : (globalRef != null ? `u:${globalRef}` : ''),
      weight_unit_id: globalRef,
      weight_unit_override_id: overrideRef,
    }
  }
  showUnitDialog.value = true
}

// 加载未映射单位（来自菜谱的 count 类型单位，尚未配置 Override）
const loadUnmappedUnits = async () => {
  try {
    const response = await api.get(`/entities/product/${productId.value}/units/unmapped-units`)
    unmappedUnits.value = response || []
  } catch (e) {
    unmappedUnits.value = []
  }
}

// 快速添加未映射单位
const quickAddUnmappedUnit = (item: UnmappedUnitItem) => {
  openUnitDialog(item.unit_name)
}

// 保存单位
const saveEntityUnit = async () => {
  if (!unitForm.value.unit_name.trim()) {
    showMessage(t('products.unitNameRequired'), 'error')
    return
  }
  // 单位选择：'u:<id>' 全局质量/体积单位，'o:<id>' 自定义单位（本商品或关联原料），
  // 两者互斥（后端要求 weight_unit_id 与 weight_unit_override_id 只能给一个）
  const weightUnitOverrideId = unitForm.value.weight_unit_override_id
  const weightUnitId = weightUnitOverrideId != null ? null : unitForm.value.weight_unit_id
  if (weightUnitOverrideId != null && weightUnitOverrideId === unitForm.value.id) {
    showMessage(t('products.unitWeightUnitSelf'), 'error')
    return
  }
  savingUnit.value = true
  try {
    const payload = {
      unit_name: unitForm.value.unit_name,
      // 换算系数已从界面移除：语义由「量 + 单位」表达（1箱 = 12 盒 → 量 12、单位 盒），
      // 固定写 1 以填满 DB 列；旧数据的非 1 系数仅在列表显示时继续乘算。
      conversion_factor: 1,
      weight_per_unit: unitForm.value.weight_per_unit,
      weight_unit_id: weightUnitId,
      weight_unit_override_id: weightUnitOverrideId,
      is_default: unitForm.value.is_default
    }
    if (unitForm.value.id) {
      await api.put(`/entities/product/${productId.value}/units/${unitForm.value.id}`, payload)
    } else {
      await api.post(`/entities/product/${productId.value}/units`, payload)
    }
    if (userStore.user?.is_admin) {
      showMessage(t('products.saved'), 'success')
      showUnitDialog.value = false
      await loadEntityUnits()
      await loadUnmappedUnits()
    } else {
      showMessage(t('products.proposalSubmitted'), 'info')
      showUnitDialog.value = false
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.saveFailed'), 'error')
  } finally {
    savingUnit.value = false
  }
}

// 删除单位
const deleteEntityUnit = async (unitId: number) => {
  if (!(await ask({ text: t('products.deleteUnitConfirm'), color: 'error', confirmText: t('products.deleteProduct') }))) return
  try {
    await api.delete(`/entities/product/${productId.value}/units/${unitId}`)
    if (userStore.user?.is_admin) {
      showMessage(t('products.deleted'), 'success')
      await loadEntityUnits()
      await loadUnmappedUnits()
    } else {
      showMessage(t('products.deleteProposalSubmitted'), 'info')
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.deleteFailed'), 'error')
  }
}

// 打开密度对话框
const openDensityDialog = (density?: EntityDensity) => {
  if (density) {
    densityForm.value = {
      id: density.id,
      // 按当前输入单位显示（后端存储为 kg/m³）；Number() 兜底防 density 为 string
      density: densityInputUnit.value === 'g/cm3' ? Number(density.density) / 1000 : Number(density.density),
      temperature: density.temperature,
      source: density.source
    }
  } else {
    densityForm.value = {
      id: null,
      density: null,
      temperature: null,
      source: null
    }
  }
  showDensityDialog.value = true
}

// 保存密度
const saveDensity = async () => {
  if (!densityForm.value.density) {
    showMessage(t('products.densityRequired'), 'error')
    return
  }
  savingDensity.value = true
  try {
    // 转换为 kg/m³ 后存储
    let density = densityForm.value.density
    if (densityInputUnit.value === 'g/cm3') {
      density = density * 1000
    }
    await api.post(`/entities/product/${productId.value}/density`, {
      density: density,
      temperature: densityForm.value.temperature,
      source: densityForm.value.source
    })
    if (userStore.user?.is_admin) {
      showMessage(t('products.saved'), 'success')
      showDensityDialog.value = false
      await loadDensity()
    } else {
      showMessage(t('products.proposalSubmitted'), 'info')
      showDensityDialog.value = false
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.saveFailed'), 'error')
  } finally {
    savingDensity.value = false
  }
}

// 删除密度
const deleteDensity = async (densityId: number) => {
  if (!(await ask({ text: t('products.deleteDensityConfirm'), color: 'error', confirmText: t('products.deleteProduct') }))) return
  try {
    await api.delete(`/entities/product/${productId.value}/density/${densityId}`)
    if (userStore.user?.is_admin) {
      showMessage(t('products.deleted'), 'success')
      entityDensity.value = null
    } else {
      showMessage(t('products.deleteProposalSubmitted'), 'info')
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.deleteFailed'), 'error')
  }
}

// 快速记录价格
const showQuickPriceDialog = ref(false)

const openQuickPriceDialog = () => {
  showQuickPriceDialog.value = true
}

const onQuickPriceSaved = () => {
  loadData()
}

// 提示消息
const snackbar = ref({
  show: false,
  message: '',
  color: 'success'
})

// 营养素配置（默认显示的营养素）——能量单位跟随用户偏好
const coreNutritionItems = computed(() => [
  { key: CORE_NUTRIENT_KEYS[0], label: nutrientLabel(CORE_NUTRIENT_KEYS[0]), unit: energyUnit.value },
  { key: CORE_NUTRIENT_KEYS[1], label: nutrientLabel(CORE_NUTRIENT_KEYS[1]), unit: 'g' },
  { key: CORE_NUTRIENT_KEYS[2], label: nutrientLabel(CORE_NUTRIENT_KEYS[2]), unit: 'g' },
  { key: CORE_NUTRIENT_KEYS[3], label: nutrientLabel(CORE_NUTRIENT_KEYS[3]), unit: 'g' },
  { key: CORE_NUTRIENT_KEYS[4], label: nutrientLabel(CORE_NUTRIENT_KEYS[4]), unit: 'mg' },
])

// 营养素排序顺序（展开时这些营养素排在前面）
const nutrientSortOrder = DEFAULT_NUTRIENT_NAMES

// 展开状态
const showAllNutrients = ref(false)

// 营养素排序辅助函数
const sortNutrients = (items: any[]) => {
  return items.sort((a, b) => {
    const indexA = nutrientSortOrder.indexOf(a.key)
    const indexB = nutrientSortOrder.indexOf(b.key)

    // 如果都在排序列表中，按排序顺序
    if (indexA !== -1 && indexB !== -1) {
      return indexA - indexB
    }
    // 如果只有A在排序列表中，A排在前面
    if (indexA !== -1) {
      return -1
    }
    // 如果只有B在排序列表中，B排在前面
    if (indexB !== -1) {
      return 1
    }
    // 都不在排序列表中，按原顺序
    return 0
  })
}

// 根据展开状态返回要显示的营养素列表
const displayNutritionItems = computed(() => {
  if (!nutritionData.value?.nutrition) return []

  const coreNutrients = nutritionData.value.nutrition.core_nutrients || {}
  const allNutrients = nutritionData.value.nutrition.all_nutrients || {}

  // 常用营养素（从 core_nutrients 获取，因为键名是中文）
  const coreItems = coreNutritionItems.value
    .filter(item => coreNutrients[item.key])
    .map(item => ({
      key: item.key,
      label: item.label,
      unit: (coreNutrients[item.key] as any).unit || item.unit,
      isCore: true
    }))

  if (!showAllNutrients.value) {
    return coreItems
  }

  // 获取核心营养素的键集合（用于过滤）
  const coreKeys = new Set(coreNutritionItems.value.map(ci => ci.key))

  // 其他营养素（从 all_nutrients 获取，键已经是中文了）
  const availableKeys = Object.keys(allNutrients).filter(key => {
    const data = allNutrients[key]
    return data && typeof data === 'object' && 'value' in data
  })

  const otherItems = availableKeys
    .filter(key => {
      // 后端已经将键转为中文，直接检查是否是核心营养素
      return !coreKeys.has(key)
    })
    .map(key => {
      return {
        key: key,
        label: NUTRITION_LABEL_MAP[key] || key,
        unit: (allNutrients[key] as any).unit || '',
        isCore: false
      }
    })

  // 排序
  const sortedItems = sortNutrients([...coreItems, ...otherItems])

  return sortedItems
})

// 其他营养素数量（用于按钮文案）
const otherNutrientsCount = computed(() => {
  if (!nutritionData.value?.nutrition?.all_nutrients) return 0

  const allNutrients = nutritionData.value.nutrition.all_nutrients

  // 获取核心营养素的键集合
  const coreKeys = new Set(coreNutritionItems.value.map(ci => ci.key))

  const availableKeys = Object.keys(allNutrients).filter(key => {
    const data = allNutrients[key]
    return data && typeof data === 'object' && 'value' in data
  })

  return availableKeys.filter(key => {
    // 后端已经将键转为中文，直接检查是否是核心营养素
    return !coreKeys.has(key)
  }).length
})

// 从后端返回的嵌套结构中提取营养值
const getNutritionValue = (item: any) => {
  if (!nutritionData.value?.nutrition) return null

  // 如果是核心营养素，从 core_nutrients 获取（中文键）
  if (item.isCore) {
    const nutrient = nutritionData.value.nutrition.core_nutrients?.[item.key]
    return nutrient?.value
  }

  // 否则从 all_nutrients 获取（使用中文键，后端已转换）
  const nutrient = nutritionData.value.nutrition.all_nutrients?.[item.key]
  return nutrient?.value
}

const getNutritionUnit = (item: any) => {
  if (!nutritionData.value?.nutrition) return null

  // 如果是核心营养素，从 core_nutrients 获取（中文键）
  if (item.isCore) {
    const nutrient = nutritionData.value.nutrition.core_nutrients?.[item.key]
    return nutrient?.unit
  }

  // 否则从 all_nutrients 获取（使用中文键，后端已转换）
  const nutrient = nutritionData.value.nutrition.all_nutrients?.[item.key]
  return nutrient?.unit
}

const getNutritionNRV = (item: any) => {
  if (!nutritionData.value?.nutrition) return '-'

  let nutrient: any

  // 如果是核心营养素，从 core_nutrients 获取（中文键）
  if (item.isCore) {
    nutrient = nutritionData.value.nutrition.core_nutrients?.[item.key]
  } else {
    // 否则从 all_nutrients 获取（使用中文键，后端已转换）
    nutrient = nutritionData.value.nutrition.all_nutrients?.[item.key]
  }

  if (!nutrient) return '-'

  // 如果 standard 是"无标准"或类似的，表示没有推荐摄入量，显示 "-"
  if (nutrient.standard && NO_STANDARD_VALUES.includes(nutrient.standard)) {
    return '-'
  }

  // 如果 nrp_pct 是 undefined 或 null，显示 "-"
  if (nutrient.nrp_pct === undefined || nutrient.nrp_pct === null) {
    return '-'
  }

  // 显示实际百分比
  return formatNumber(nutrient.nrp_pct, localeStore.effectiveFormatLocale, {
    minimumFractionDigits: 1,
    maximumFractionDigits: 1,
  })
}

// 单条记录 → 归一化价格点（按用户质量偏好单位）。综合序列与商家对比序列共用。
const toProductChartPoint = (record: any): AsOfPricePoint | null => {
  if (!record?.recorded_at) return null
  const date = new Date(record.recorded_at)
  if (isNaN(date.getTime())) return null

  // 按记录单位类型归一化到 ¥/斤：质量记录直接换算，计数记录经
  // weight_per_unit 折算；无法归一化（如纯计数且无覆盖）的记录跳过，
  // 不污染质量口径的趋势。这是鸡蛋「价格趋势很离谱」的根因。
  const np = normalizeRecordToJin(
    {
      price: parseFloat(String(record.price)) || 0,
      exchange_rate: record.exchange_rate,
      standard_quantity: record.standard_quantity,
      quantity: record.quantity,
      unit_id: record.unit_id,
      standard_unit_id: record.standard_unit_id,
    },
    priceUnits.value,
    priceOverrides.value,
    priceDensities.value,
    'ingredient',
    product.value?.ingredient_id ?? 0,
  )
  if (np.pricePerJin == null) return null
  // 再按用户质量偏好单位折算（convertFromJin 未知单位时保持斤）
  const unitPrice = convertFromJin(np.pricePerJin) ?? np.pricePerJin

  return { product_id: record.product_id ?? null, date, value: unitPrice }
}

// 归一化后的价格点（按用户质量偏好单位），供图表与价格卡片共用
const chartPricePoints = computed<AsOfPricePoint[]>(() => {
  const points: AsOfPricePoint[] = []
  for (const record of chartPriceRecords.value) {
    const p = toProductChartPoint(record)
    if (p) points.push(p)
  }
  return points
})

// 当前图表区间（用于编辑/删除后刷新 + 计算 as-of 序列起点）
const currentChartFilter = ref<'week' | 'month' | 'quarter' | 'year' | 'all'>('month')

// 图表区间起点（本地日）；「全部」为 undefined。传给 as-of 序列用于：
//   ① 截断序列起点；② 只有一个记录日时按最早已知价向前补齐（避免单点空白图）。
const chartRangeStartDay = computed<string | undefined>(() => {
  const startDateMap: Record<string, Date | undefined> = {
    week: daysAgo(7),
    month: daysAgo(30),
    quarter: daysAgo(90),
    year: daysAgo(365),
    all: undefined,
  }
  const start = startDateMap[currentChartFilter.value]
  return start ? (toLocalDayKey(start) ?? undefined) : undefined
})

// 图表数据：逐日 as-of（每个商品的最近一次价向前携带；全部超期时放开），
// 与原料详情、后端迷你图同口径——所选区间内没有新记录时也要画出最近一次
// 已知价，否则「近一个月没有更新」会被显示成「暂无价格历史数据」。
const chartData = computed(() => {
  const points = chartPricePoints.value
  if (points.length === 0) return []

  // 每个自然日的记录条数（「记录数」用）；由 as-of 携带出来的日期不显示条数
  const recordCountByDay = new Map<string, number>()
  for (const p of points) {
    const day = toLocalDayKey(p.date)
    if (!day) continue
    recordCountByDay.set(day, (recordCountByDay.get(day) ?? 0) + 1)
  }

  // 单商品视图「按商品」区间会退化成均价线：区间改按「记录」口径 as-of 携带，
  // 与「最新价格」卡片的区间（最近一次记录日的记录价区间）一致。
  // recorded：当天是否真有价格记录（趋势图只在这些日子画点）。
  return buildWeightedAsOfDailySeries(points, () => 50, {
    bandFromRecords: true,
    startDay: chartRangeStartDay.value,
    backfillSparse: true,
  }).map((d) => ({
    date: d.date,
    min: d.min,
    max: d.max,
    avg: d.avg,
    count: recordCountByDay.get(d.date) ?? 0,
    recorded: recordCountByDay.has(d.date),
  }))
})

// 按商家对比序列：同一批记录按 merchant_id 分组，每组内沿用相同归一化与 as-of 口径
//（单商品无跨商品加权，权重恒 50；区间口径与主序列一致 bandFromRecords）。
const merchantComparisonSeries = computed(() => {
  if (!chartPriceRecords.value || chartPriceRecords.value.length === 0) return []
  const byMerchant = new Map<number | null, AsOfPricePoint[]>()
  const nameById = new Map<number, string>()
  for (const record of chartPriceRecords.value) {
    const p = toProductChartPoint(record)
    if (!p) continue
    const mid = (record.merchant_id ?? null) as number | null
    if (mid != null && !nameById.has(mid) && record.merchant_name) {
      nameById.set(mid, record.merchant_name)
    }
    if (!byMerchant.has(mid)) byMerchant.set(mid, [])
    byMerchant.get(mid)!.push(p)
  }
  const out: Array<{ merchantId: number | null; name: string; data: Array<{ date: string; min: number; max: number; avg: number; count: number; recorded: boolean }> }> = []
  for (const [mid, points] of byMerchant) {
    // 该商家真实有记录的日子（as-of 携带日不画点）
    const recordDays = new Set<string>()
    for (const p of points) {
      const day = toLocalDayKey(p.date)
      if (day) recordDays.add(day)
    }
    const series = buildWeightedAsOfDailySeries(points, () => 50, {
      bandFromRecords: true,
      startDay: chartRangeStartDay.value,
      backfillSparse: true,
    }).map((d) => ({ date: d.date, min: d.min, max: d.max, avg: d.avg, count: d.count, recorded: recordDays.has(d.date) }))
    if (series.length === 0) continue
    const name = mid == null
      ? t('prices.unknownMerchant')
      : (nameById.get(mid) || t('recipes.merchantFallbackName', { id: mid }))
    out.push({ merchantId: mid, name, data: series })
  }
  return out
})

// 最新一次记录日的区间/条数（价格卡片右侧展示；不从图表尾点取，尾点可能是携带日）
const latestRecordStats = computed(() => {
  const byDay = new Map<string, number[]>()
  for (const p of chartPricePoints.value) {
    const day = toLocalDayKey(p.date)
    if (!day || p.value == null || !isFinite(Number(p.value))) continue
    if (!byDay.has(day)) byDay.set(day, [])
    byDay.get(day)!.push(Number(p.value))
  }
  const days = [...byDay.keys()].sort()
  if (days.length === 0) return null
  const prices = byDay.get(days[days.length - 1])!.sort((a, b) => a - b)
  return { min: prices[0], max: prices[prices.length - 1], count: prices.length }
})

// 图表使用用户偏好的质量单位（默认斤）
const chartUnit = computed(() => massUnitLabel.value)

// ---- 跨地区对比（维度切换：商家 / 地区） ----
const priceDimension = ref<'merchant' | 'region'>('merchant')
const regionCandidates = ref<RegionMetaLite[]>([])
const regionNamesById = ref<Map<number, string>>(new Map())
const regionPriceCards = ref<RegionPriceCard[]>([])
const loadingRegionPrices = ref(false)
const hasRegionComparison = computed(() => regionCandidates.value.length >= 2)
let regionPricesLoaded = false

const loadRegionCandidates = async () => {
  regionCandidates.value = await fetchPricedRegions()
  regionNamesById.value = new Map(regionCandidates.value.map(r => [r.region_id, r.display_name]))
}

const loadRegionPrices = async () => {
  if (!product.value?.id) return
  loadingRegionPrices.value = true
  try {
    const res = await loadEntityRegionPrices('product', product.value.id)
    regionPriceCards.value = res.cards
  } catch {
    regionPriceCards.value = []
  } finally {
    loadingRegionPrices.value = false
  }
}

// 首次切到「地区」时才拉地区价格卡（候选列表轻量，随页面加载）
watch(priceDimension, (dim) => {
  if (dim === 'region' && !regionPricesLoaded) {
    regionPricesLoaded = true
    loadRegionPrices()
  }
})

// 按地区对比序列：与原料详情同构——同一批图表记录按 merchant_region_id
// 分组，分组内沿用主序列的归一与 as-of 加权口径（商品实体等权）。
const regionComparisonSeries = computed<RegionSeries[]>(() =>
  buildRegionSeriesFromRecords(chartPriceRecords.value, {
    toPoint: (record: any) => toProductChartPoint(record),
    weightOf: () => 50,
    startDay: chartRangeStartDay.value,
    namesById: regionNamesById.value,
    unknownLabel: t('compare.unknownRegion'),
  }),
)

// 单位选项
const unitOptions = LOCAL_UNIT_VALUES

// 加载按商家分组的最新价格
const loadMerchantPrices = async () => {
  loadingMerchantPrices.value = true
  try {
    const response = await api.get(`/products/entity/${productId.value}/latest-price-by-merchant`, {
      params: { region_id: null },
    })
    merchantPrices.value = response.prices || []
    merchantPriceUnit.value = response.unit || null
  } catch (e) {
    merchantPrices.value = []
    merchantPriceUnit.value = null
  } finally {
    loadingMerchantPrices.value = false
  }
}

// 加载同一原料下的关联商品
const loadSiblingProducts = async () => {
  if (!product.value?.ingredient_id) {
    siblingProducts.value = []
    return
  }

  loadingSiblings.value = true
  try {
    const response = await api.get('/products/entity', {
      params: {
        ingredient_ids: String(product.value.ingredient_id),
        limit: 50
      }
    })
    // 过滤掉当前商品
    const items = (response.items || []) as SiblingProduct[]
    siblingProducts.value = items.filter((item: SiblingProduct) => item.id !== productId.value)

    // 加载每个关联商品的最新价格
    for (const sibling of siblingProducts.value) {
      try {
        const detail = await api.get(`/products/entity/${sibling.id}`)
        sibling.latest_price = detail.latest_price
        sibling.latest_price_unit = detail.latest_price_unit
      } catch {
        // 忽略单个商品的加载失败
      }
    }
  } catch (e) {
    siblingProducts.value = []
  } finally {
    loadingSiblings.value = false
  }
}

// 合并对话框打开时重置选择
const onMergeDialogToggle = (open: boolean) => {
  if (open) {
    selectedMergeTarget.value = null
  }
}

// 执行合并
const doMerge = async () => {
  if (!selectedMergeTarget.value) return

  merging.value = true
  try {
    const result = await api.post(`/products/entity/${productId.value}/merge-into/${selectedMergeTarget.value.id}`)
    showMergeDialog.value = false
    selectedMergeTarget.value = null
    const hasMergeResult = !!(result.target_id)
    snackbar.value = { show: true, message: result.message || t('products.mergeSuccess'), color: hasMergeResult ? 'success' : 'info' }
    // 管理员直写：跳转到目标商品；普通用户提议：留在当前页
    if (result.target_id) {
      await router.push(`/data/products/${result.target_id}`)
      loadData()
    }
  } catch (e: any) {
    const msg = getErrorMessage(e, t('products.mergeFailed'))
    snackbar.value = { show: true, message: msg, color: 'error' }
  } finally {
    merging.value = false
  }
}

// 加载数据
const loadData = async () => {
  loading.value = true
  error.value = null

  try {
    // 只加载商品基本信息（名称、品牌、条码、标签、最新价格等）
    const response = await api.get(`/products/entity/${productId.value}`)
    product.value = response
    pendingProposal.value = response.pending_proposal || null
    // 加载当前用户所有 pending 提议（用于单位/密度区域按 payload 关联显示横幅）
    loadPendingProposals()
    setDetailTitle(response.name, t('detailTypes.product'), t('pageTitle.detailFallback'))
    // 基本数据到位，立即渲染页面
    loading.value = false

    // 后台分别加载其他数据，互不影响
    loadMerchantPrices()
    loadRegionCandidates()
    loadPriceRecords()
    loadChartPriceRecords(daysAgo(30))  // 图表默认加载近 30 天（月）
    loadNutritionData()
   loadEntityUnits()
   loadDensity()
   loadPriceNormalizeData()
   loadUnmappedUnits()
   ensureWeightUnits()
    loadSiblingProducts()
  } catch (e: any) {
    console.error('Failed to load products', e)
    error.value = getErrorMessage(e, t('products.loadFailed'))
    loading.value = false
  }
}

// 加载价格记录
const loadPriceRecords = async () => {
  loadingPrices.value = true
  try {
    const skip = (pricePage.value - 1) * pricePageSize.value
    const response = await api.get('/products', {
      params: {
        product_id: productId.value,
        skip,
        limit: pricePageSize.value
      }
    })
    priceRecords.value = response.items || []
    priceTotal.value = response.total || 0
  } catch (e) {
    console.error('Failed to load price records', e)
    priceRecords.value = []
  } finally {
    loadingPrices.value = false
  }
}

// 今天往前 n 天的日期
const daysAgo = (n: number): Date => {
  const d = new Date()
  d.setDate(d.getDate() - n)
  return d
}

// 请求图表价格记录并合并进累积池；返回本次请求命中的记录条数
const fetchChartPriceRecords = async (start?: Date): Promise<number> => {
  const params: Record<string, any> = {
    product_id: productId.value,
    limit: 1000,
    region_id: null,
  }
  if (start) {
    params.start_date = start.toISOString().split('T')[0]
  }
  const response = await api.get('/products', {
    params,
    timeout: start ? undefined : LONG_REQUEST_TIMEOUT,  // 「全部」用长超时
  })
  const items = response.items || []
  // 按 id 去重合并
  const existing = new Set(chartPriceRecords.value.map(r => r.id))
  for (const r of items) {
    if (!existing.has(r.id)) {
      chartPriceRecords.value.push(r)
    }
  }
  // 更新已覆盖范围（取更早）
  if (start) {
    chartEarliestDate.value = (chartEarliestDate.value instanceof Date && chartEarliestDate.value < start)
      ? chartEarliestDate.value
      : start
  } else {
    chartEarliestDate.value = null
  }
  return items.length
}

// 累积池中最早的价格记录日（YYYY-MM-DD）；池为空时 null。
// 用于判断池里是否已含「不晚于区间起点」的 as-of 携带起点。
const chartPoolStartDay = computed<string | null>(() => {
  let earliest: string | null = null
  for (const record of chartPriceRecords.value) {
    const day = record?.recorded_at ? toLocalDayKey(record.recorded_at) : null
    if (!day) continue
    if (earliest === null || day < earliest) earliest = day
  }
  return earliest
})

// 加载图表价格记录（按时间区间累积）
// startDate 为空表示「全部」；「全部」请求放宽超时到 30s，规避前端 10s 上限
const loadChartPriceRecords = async (startDate?: Date) => {
  // 判断是否需要发请求（已覆盖则跳过）
  let needFetch = false
  if (startDate) {
    if (chartEarliestDate.value === undefined) {
      needFetch = true
    } else if (chartEarliestDate.value === null) {
      needFetch = false  // 已全量，已覆盖
    } else {
      // startDate 早于已覆盖日期时才需要补拉更早数据
      needFetch = startDate < chartEarliestDate.value
    }
  } else {
    // 「全部」：仅当未全量时请求
    needFetch = chartEarliestDate.value !== null
  }
  if (!needFetch) return

  loadingChartPrices.value = true
  try {
    await fetchChartPriceRecords(startDate)
    // 区间请求返回后，只要池里没有「不晚于区间起点」的记录，就说明缺少 as-of 携带
    // 起点（数据整体陈旧，或区间内只有今天一条新记录、更早记录被 start_date 挡掉）
    // → 回退全量，否则序列只剩一个点，图表看起来是空的。
    if (shouldLoadFullPriceHistory({
      windowStart: startDate,
      poolStartDay: chartPoolStartDay.value,
    })) {
      await fetchChartPriceRecords(undefined)
    }
  } catch (e) {
    console.error('Failed to load chart price records', e)
  } finally {
    loadingChartPrices.value = false
  }
}

// 图表区间切换：按时间区间发起请求
const onPriceTrendFilterChange = (filter: 'week' | 'month' | 'quarter' | 'year' | 'all') => {
  currentChartFilter.value = filter
  const startDateMap: Record<string, Date | undefined> = {
    week: daysAgo(7),
    month: daysAgo(30),
    quarter: daysAgo(90),
    year: daysAgo(365),
    all: undefined,
  }
  loadChartPriceRecords(startDateMap[filter])
}

// 重置图表缓存并重新加载当前区间（用于价格记录变更后刷新）
const refreshChart = () => {
  chartPriceRecords.value = []
  chartEarliestDate.value = undefined
  const startDateMap: Record<string, Date | undefined> = {
    week: daysAgo(7),
    month: daysAgo(30),
    quarter: daysAgo(90),
    year: daysAgo(365),
    all: undefined,
  }
  loadChartPriceRecords(startDateMap[currentChartFilter.value])
}

// 加载营养数据
const loadNutritionData = async () => {
  if (!product.value?.ingredient_id) {
    nutritionData.value = null
    nutritionPendingProposal.value = null
    return
  }

  loadingNutrition.value = true
  try {
    const response = await api.get(`/nutrition/products/${productId.value}/nutrition`)
    nutritionData.value = response
    nutritionPendingProposal.value = response.pending_proposal || null
  } catch (e) {
    nutritionData.value = null
    nutritionPendingProposal.value = null
  } finally {
    loadingNutrition.value = false
  }
}

// 加载商家列表
const loadMerchants = async () => {
  try {
    const response = await api.get('/merchants', { params: { limit: 100 } })
    merchants.value = response.items || []
  } catch (e) {
    merchants.value = []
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

// 监听选中的原料对象，同步 ingredient_id 到表单
watch(selectedIngredient, (newIngredient) => {
  basicEditForm.value.ingredient_id = newIngredient?.id || null
  loadSpecGroups()
}, { immediate: true })

// === 基本信息内联编辑 ===
const startEditBasicInfo = () => {
  if (!product.value) return
  basicEditForm.value = {
    name: product.value.name || '',
    barcodes: [...(product.value.barcodes || [])],
    spec_group_id: product.value.spec_group_id ?? null,
    ingredient_id: product.value.ingredient_id || null,
    spec_amount: (product.value as any).spec_amount != null ? Number((product.value as any).spec_amount) : null,
    spec_unit_id: (product.value as any).spec_unit_id ?? null,
    spec_package_unit_id: null,
    tags: [...(product.value.tags || [])],
    aliases: [...(product.value.aliases || [])],
    priceWeight: (product.value as any).price_weight ?? 50,
    myWeight: null,
    globalWeightReadOnly: (product.value as any).price_weight ?? 50,
  }
  loadSpecUnitOptions()
  loadSpecPackageFromUnits(product.value.id)
  // 拉取当前用户生效权重（覆盖 > 全局）
  getProductMyWeight(product.value.id).then((res: any) => {
    basicEditForm.value.globalWeightReadOnly = res.global_weight
    basicEditForm.value.priceWeight = res.global_weight
    if (res.source === 'override') {
      basicEditForm.value.myWeightEnabled = true
      basicEditForm.value.myWeight = res.override_weight
    } else {
      basicEditForm.value.myWeightEnabled = false
      basicEditForm.value.myWeight = res.global_weight  // 滑块初值跟全局，勾选时从这开始
    }
  }).catch(() => {})
  // 加载原料列表
  if (product.value.ingredient_id) {
    loadIngredients().then(() => {
      const currentIngredient = ingredients.value.find(i => i.id === product.value.ingredient_id)
      if (currentIngredient) {
        selectedIngredient.value = currentIngredient
        ingredientSearch.value = currentIngredient.name
      } else {
        // 如果当前原料不在前 100 条结果中，单独获取并加入列表
        api.get(`/ingredients/${product.value!.ingredient_id}`).then((ingredient: Ingredient) => {
          if (ingredient) {
            ingredients.value.unshift(ingredient)
            selectedIngredient.value = ingredient
            ingredientSearch.value = ingredient.name
          }
        }).catch(err => {
          console.error('Failed to get current linked ingredient', err)
        })
      }
    })
  } else {
    loadIngredients()
  }
  editingBasicInfo.value = true
}

const cancelEditBasicInfo = () => {
  editingBasicInfo.value = false
  selectedIngredient.value = null
  ingredientSearch.value = ''
}

const saveBasicInfo = async () => {
  if (!basicEditForm.value.name.trim()) {
    showMessage(t('products.productNameRequired'), 'error')
    return
  }
  if (!basicEditForm.value.ingredient_id) {
    showMessage(t('products.selectIngredientRequired'), 'error')
    return
  }

  saving.value = true
  try {
    const payload: any = {
      name: basicEditForm.value.name,
      ingredient_id: basicEditForm.value.ingredient_id,
      tags: basicEditForm.value.tags,
      aliases: basicEditForm.value.aliases,
      spec_group_id: basicEditForm.value.spec_group_id ?? null,
      spec_amount: basicEditForm.value.spec_amount,
      spec_unit_id: basicEditForm.value.spec_unit_id,
    }
    const previousBarcodes = [...(product.value?.barcodes || [])]
    // 全局 price_weight 仅管理员可改（后端也会剔除普通用户的）
    if (userStore.user?.is_admin) {
      payload.price_weight = basicEditForm.value.priceWeight
    }
    const response = await api.put(`/products/entity/${productId.value}`, payload)
    // 条码是子资源：新增直接生效，删除普通用户走审核
    const nextBarcodes = [...basicEditForm.value.barcodes]
    for (const code of nextBarcodes) {
      if (!previousBarcodes.includes(code)) {
        await api.post(`/products/entity/${productId.value}/barcodes`, {
          barcode: code,
          barcode_type: 'internal',
          is_primary: false,
        })
      }
    }
    for (const code of previousBarcodes) {
      if (!nextBarcodes.includes(code)) {
        const rows: any[] = await api.get(`/products/entity/${productId.value}/barcodes`)
        const row = (rows || []).find((item: any) => item.barcode === code)
        if (row) await api.delete(`/products/entity/barcodes/${row.id}`)
      }
    }
    // 换绑了关联原料且变更已落地（管理员直写）→ 商品自定义单位里引用旧原料单位的行
    // 会失效：先按名字改指向同名单位（新原料同名优先，其次全局同名），实在没有才移除。
    // 普通用户的换绑走待审（可能被驳回），此时不动数据。
    //
    // 注意：本页 snackbar 是单槽位（后一条覆盖前一条），提示若在这里直接弹，
    // 会被下面的「商品信息已保存」覆盖掉 → 用户反馈「删了但没有提示」。
    // 所以这里收集结果，和成功提示合并成一条。
    const adjustmentNotices: string[] = []
    const previousIngredientId = product.value?.ingredient_id ?? null
    const nextIngredientId = Number(basicEditForm.value.ingredient_id)
    if (
      userStore.user?.is_admin
      && previousIngredientId != null
      && nextIngredientId !== Number(previousIngredientId)
    ) {
      const { retargeted, removed, pending } = await reconcileUnitsAfterIngredientChange(
        productId.value,
        nextIngredientId,
        previousIngredientId,
      )
      if (retargeted.length > 0) {
        adjustmentNotices.push(
          t('products.danglingUnitsRetargeted', { names: retargeted.join(', ') }),
        )
      }
      if (removed.length > 0) {
        const names = removed.join(', ')
        adjustmentNotices.push(
          pending
            ? t('products.danglingUnitsRemovePending', { names })
            : t('products.danglingUnitsRemoved', { names }),
        )
      }
    }
    // 我的权重覆盖：开关开 → set；关 → delete（用回全局）
    if (basicEditForm.value.myWeightEnabled) {
      await setProductMyWeight(productId.value, basicEditForm.value.myWeight).catch(() => {})
    } else {
      await deleteProductMyWeight(productId.value).catch(() => {})
    }
    if (userStore.user?.is_admin) {
      product.value = response
      // 重新加载营养数据（原料变更可能影响营养数据）
      await loadNutritionData()
      editingBasicInfo.value = false
      selectedIngredient.value = null
      ingredientSearch.value = ''
      // 有单位被改指向/移除时合并成一条警示（含「已保存」信息），避免被成功提示覆盖
      showMessage(
        [t('products.basicInfoSaved'), ...adjustmentNotices].join(' · '),
        adjustmentNotices.length > 0 ? 'warning' : 'success',
      )
    } else {
      editingBasicInfo.value = false
      showMessage(t('products.proposalSubmitted'), 'info')
      // 重新加载详情，刷新 pending_proposal 以显示草稿覆盖（横幅+字段覆盖）
      await loadData()
    }
    // 包装单位换算（袋=1.2kg）→ 商品自定义默认单位（同名更新/新建；不阻塞保存）
    await syncSpecPackageOverride(productId.value)
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.saveFailed'), 'error')
  } finally {
    saving.value = false
  }
}

// === 营养成分内联编辑 ===
const startEditNutrition = () => {
  const items: NutritionEditItem[] = []
  // 只加载商品自身的自定义营养数据（mixin 模式：不显示从原料继承的）
  const customNutrients = nutritionData.value?.custom_nutrition_data?.all_nutrients || {}
  const addedKeys = new Set<string>()

  for (const [key, data] of Object.entries(customNutrients)) {
    if (!data || typeof data !== 'object' || !('value' in data)) continue

    let engKey = (data as any)?.original_key || (data as any)?.key || key
    engKey = NUTRIENT_PARENT_MAP[engKey] || engKey
    if (addedKeys.has(engKey)) continue

    const def = findNutrientDef(engKey)
    const zhName = ENGLISH_TO_CHINESE_MAP[engKey] || key
    const label = NUTRITION_LABEL_MAP[zhName] || zhName

    items.push({
      key: engKey,
      name: def ? def.label : label,
      value: data.value ?? null,
      unit: data.unit || (def ? def.defaultUnit : 'g'),
      units: def ? def.units : ['g', 'mg', 'μg'],
    })
    addedKeys.add(engKey)
  }

  // 按核心顺序排序
  const orderMap = new Map(NUTRIENT_DEFINITIONS.value.map((n, i) => [n.key, i]))
  items.sort((a, b) => {
    const oa = orderMap.get(a.key) ?? 999
    const ob = orderMap.get(b.key) ?? 999
    return oa - ob
  })

  const chKey = (key: string) => ENGLISH_TO_CHINESE_MAP[key] || key
  items.sort((a, b) => {
    const ca = chKey(a.key)
    const cb = chKey(b.key)
    const ia = nutrientSortOrder.indexOf(ca)
    const ib = nutrientSortOrder.indexOf(cb)
    if (ia !== -1 && ib !== -1) return ia - ib
    if (ia !== -1) return -1
    if (ib !== -1) return 1
    return 0
  })

  // 无任何自定义营养数据：预填营养成分表常见五项（能量 kJ / 蛋白质 / 脂肪 /
  // 碳水化合物 / 钠 mg）。用户只是点进来看看的话，保存时不会写任何数据。
  if (items.length === 0) {
    items.push(...buildDefaultNutrientRows(NUTRIENT_DEFINITIONS.value))
  }

  nutritionHadData.value = items.some(item => item.value != null)
  nutritionEditItems.value = items
  nutritionBasis.value = readNutritionBasis(nutritionData.value)
  void loadNutritionBasisOptions()
  editingNutrition.value = true
}

// 展示态也要用数据里的基准（标题「（每 X 单位）」在未编辑时同样要准）
watch(nutritionData, () => {
  nutritionBasis.value = readNutritionBasis(nutritionData.value)
})

const cancelEditNutrition = () => {
  editingNutrition.value = false
  nutritionEditItems.value = []
}

const removeNutrientEditItem = (index: number) => {
  nutritionEditItems.value.splice(index, 1)
}

const onNutrientKeyChange = (index: number, newKey: string) => {
  if (!newKey) return
  const variants = [newKey]
  if (ENGLISH_TO_CHINESE_MAP[newKey]) variants.push(ENGLISH_TO_CHINESE_MAP[newKey])
  for (const [eng, zh] of Object.entries(ENGLISH_TO_CHINESE_MAP)) {
    if (zh === newKey && !variants.includes(eng)) variants.push(eng)
  }
  const exists = nutritionEditItems.value.some((item, i) =>
    i !== index && variants.includes(item.key)
  )
  if (exists) {
    showMessage(t('products.nutrientExists'), 'error')
    return
  }
  const def = findNutrientDef(newKey)
  if (!def) return
  const item = nutritionEditItems.value[index]
  const oldUnit = item.unit
  const wasEmpty = !item.key
  item.key = newKey
  item.name = def.label
  item.units = [...def.units]
  // 空行选营养素 = 新建：用该营养素的默认单位（其余营养素默认 mg）；
  // 已有行换营养素时，旧单位仍可用就保留，避免静默改变已填数值的量纲。
  if (wasEmpty || !def.units.includes(oldUnit)) {
    item.unit = def.defaultUnit
  }
}

const onUnitChange = (index: number, newUnit: string) => {
  const item = nutritionEditItems.value[index]
  const oldUnit = item.unit
  if (oldUnit === newUnit) return
  if (item.value != null && item.value !== 0) {
    item.value = convertUnit(item.value, oldUnit, newUnit, item.key)
  }
  item.unit = newUnit
}

const addEmptyNutrientRow = () => {
  nutritionEditItems.value.push({
    key: '',
    name: '',
    value: null,
    unit: 'g',
    units: ['g', 'mg', 'μg', 'kcal', 'kJ', 'IU'],
  })
}

/** 拍照识别结果替换编辑行与基准（只改表单，保存仍走 saveNutritionEdit）。 */
const applyNutritionScan = (result: NutritionLabelScanResult) => {
  if (!result.nutrients.length) return
  nutritionEditItems.value = result.nutrients.map(item => {
    const def = item.key ? findNutrientDef(item.key) : undefined
    const units = def ? [...def.units] : [...new Set([item.unit, 'g', 'mg', 'μg', 'kcal', 'kJ', 'IU'])]
    const fitted = coerceNutrientUnit(item.value, item.unit, units)
    return {
      key: def ? def.key : '',
      name: def ? def.label : item.name,
      value: fitted.value,
      unit: fitted.unit,
      // 折不到候选单位（如 IU）：把标签上的单位补进候选，原样录入
      units: fitted.allowed ? units : [fitted.unit, ...units],
    }
  })
  nutritionBasis.value = { ...nutritionBasis.value, amount: result.basis.amount, unit: result.basis.unit }
}

const saveNutritionEdit = async () => {
  savingNutrition.value = true
  try {
    const groupId = product.value?.spec_group_id
    const useSharedGroup = !!groupId && !nutritionData.value?.has_product_override
    const nutrients: { name: string; value: number; unit: string; key?: string }[] = []

    for (const entry of nutritionEditItems.value) {
      // 显式 0 是有效记录（「没有记录」≠「记录为 0」），只过滤未填/负数
      if (entry.value != null && entry.value >= 0 && entry.name.trim()) {
        nutrients.push({
          name: entry.name,
          value: entry.value,
          unit: entry.unit || 'g',
          key: entry.key,
        })
      }
    }

    if (nutrients.length === 0) {
      if (!nutritionHadData.value) {
        // 只是点开编辑器、默认行一个字没填（或全删了本来就没有的数据）：
        // 不记录，也不打清空接口 —— 免得留下「已保存」的错觉。
        editingNutrition.value = false
        return
      }
      // 商品允许删除全部覆盖数据，回退到继承原料的营养成分
      // 共享数据分流：管理员直写 / 普通用户补空自动通过 / 普通用户有数据→manual 待审
      const res = useSharedGroup
        ? await api.put(`/product-spec-groups/${groupId}/nutrition`, { custom_nutrition_data: null })
        : await api.put(`/products/entity/${productId.value}/nutrition`, null)
      const isPending = res?.status === 'pending' || !!res?.proposal_id
      if (isPending) {
        // 普通用户有数据→manual 待审：营养未落地，无需刷新
        editingNutrition.value = false
        showMessage(t('products.proposalSubmitted'), 'info')
      } else {
        // 管理员直写 或 普通用户补空自动通过：营养已落地，刷新展示
        editingNutrition.value = false
        await loadNutritionData()
        showMessage(t('products.nutritionSaved'), 'success')
      }
    } else if (useSharedGroup) {
      const allNutrients: Record<string, any> = {}
      for (const n of nutrients) {
        allNutrients[n.key || n.name] = { value: n.value, unit: n.unit }
      }
      const res = await api.put(`/product-spec-groups/${groupId}/nutrition`, {
        custom_nutrition_data: {
          all_nutrients: allNutrients,
          core_nutrients: allNutrients,
          reference_amount: normalizeBasisAmount(nutritionBasis.value.amount),
          reference_unit: normalizeBasisUnit(nutritionBasis.value.unit),
        },
      })

      // 共享数据分流：管理员直写 / 普通用户补空自动通过（applied，营养已变）/
      // 普通用户有数据→manual 待审（status=pending，营养未变）。
      // 按后端返回 message 区分提示，避免普通用户待审时误报「已保存」。
      const isPending = res?.status === 'pending' || !!res?.proposal_id
      if (isPending) {
        // 普通用户有数据→manual 待审：营养未落地，无需刷新
        editingNutrition.value = false
        showMessage(t('products.proposalSubmitted'), 'info')
      } else {
        // 管理员直写 或 普通用户补空自动通过：营养已落地，刷新展示
        editingNutrition.value = false
        await loadNutritionData()
        showMessage(t('products.nutritionSaved'), 'success')
      }
    } else {
      const res = await api.post(`/nutrition/products/${productId.value}/nutrition`, {
        base_quantity: normalizeBasisAmount(nutritionBasis.value.amount),
        base_unit: normalizeBasisUnit(nutritionBasis.value.unit),
        nutrients,
        source: 'custom',
      })
      const isPending = res?.status === 'pending' || !!res?.proposal_id
      if (isPending) {
        editingNutrition.value = false
        showMessage(t('products.proposalSubmitted'), 'info')
      } else {
        editingNutrition.value = false
        await loadNutritionData()
        showMessage(t('products.nutritionSaved'), 'success')
      }
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.saveFailed'), 'error')
  } finally {
    savingNutrition.value = false
  }
}

// 保存价格记录（新增或编辑）
const savePriceRecord = async () => {
  if (!priceForm.value.price || !priceForm.value.quantity) return
  // 商品必选（编辑可换绑；未点选时选择器已清空，阻止提交）
  const selectedProductId = priceSelectedProduct.value?.id ?? null
  if (!selectedProductId) {
    showMessage(t('prices.chooseOrInputProduct'), 'error')
    return
  }

  savingPrice.value = true
  try {
    // 通用字段：备注 / 记录时间 / 计入支出（对齐价格记录页编辑对话框）
    const extra = {
      notes: priceForm.value.notes || null,
      record_type: priceForm.value.is_purchase ? 'purchase' : 'price'
    }
    if (priceForm.value.recorded_at) {
      ;(extra as any).recorded_at = new Date(priceForm.value.recorded_at).toISOString()
    }
    if (editingPriceRecord.value) {
      // 编辑模式
      await api.put(`/products/${editingPriceRecord.value.id}`, {
        product_id: selectedProductId,
        price: priceForm.value.price,
        original_quantity: priceForm.value.quantity,
        original_unit: priceForm.value.unit,
        merchant_id: priceForm.value.merchant_id,
        currency: priceCurrency.value,
        ...extra
      })
      showAddPriceDialog.value = false
      editingPriceRecord.value = null
      await loadData()
      refreshChart()
      showMessage(t('products.updated'), 'success')
    } else {
      // 新增模式
      await api.post('/products', {
        product_id: selectedProductId,
        product_name: priceSelectedProduct.value?.name,
        price: priceForm.value.price,
        original_quantity: priceForm.value.quantity,
        original_unit: priceForm.value.unit,
        merchant_id: priceForm.value.merchant_id,
        currency: priceCurrency.value,
        ...extra
      })
      showAddPriceDialog.value = false
      // 重置表单
      priceForm.value = {
        price: 0,
        quantity: 1,
        unit: priceUnitName.value,
        merchant_id: null,
        notes: '',
        recorded_at: '',
        is_purchase: true
      }
      resetPriceProduct()
      // 重新加载数据
      await loadData()
      refreshChart()
      showMessage(t('products.added'), 'success')
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.saveFailed'), 'error')
  } finally {
    savingPrice.value = false
  }
}

// 删除价格记录
const deletePriceRecord = async (id: number) => {
  if (!(await ask({ text: t('products.deletePriceRecordConfirm'), color: 'error', confirmText: t('products.deleteProduct') }))) return

  try {
    await api.delete(`/products/${id}`)
    await loadPriceRecords()
    refreshChart()
    showMessage(t('products.deleted'), 'success')
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.deleteFailed'), 'error')
  }
}

// 确认删除商品
const confirmDelete = () => {
  showDeleteDialog.value = true
}

// 拆分为原料
const handleSplitToIngredient = async () => {
  splitting.value = true
  try {
    const response = await api.post(`/products/entity/${productId.value}/split-to-ingredient`)
    const isProposal = !!(response.proposal_id)
    showMessage(response.message || t('products.splitSuccess'), isProposal ? 'info' : 'success')
    if (response.ingredient_id) {
      router.push(`/data/ingredients/${response.ingredient_id}`)
    }
  } catch (e: any) {
    const detail = e.response?.data?.detail || ''
    // 同名冲突（409）时，打开重命名对话框
    if (e.response?.status === 409) {
      splitRenameMessage.value = detail
      splitNewName.value = product.value?.name ? `${product.value.name}${newNameSuffix()}` : ''
      showSplitRenameDialog.value = true
    } else {
      showMessage(getErrorMessage(e, t('products.splitFailed')), 'error')
    }
  } finally {
    splitting.value = false
  }
}

// 用新名称确认拆分
const confirmSplitWithNewName = async () => {
  if (!splitNewName.value?.trim()) return
  splitting.value = true
  try {
    const response = await api.post(
      `/products/entity/${productId.value}/split-to-ingredient`,
      { new_name: splitNewName.value.trim() }
    )
    showSplitRenameDialog.value = false
    const isProposal = !!(response.proposal_id)
    showMessage(response.message || t('products.splitSuccess'), isProposal ? 'info' : 'success')
    if (response.ingredient_id) {
      router.push(`/data/ingredients/${response.ingredient_id}`)
    }
  } catch (e: any) {
    showMessage(getErrorMessage(e, t('products.splitFailed')), 'error')
  } finally {
    splitting.value = false
  }
}

// 删除商品
const deleteProduct = async () => {
  deleting.value = true
  try {
    await api.delete(`/products/entity/${productId.value}`)
    if (userStore.user?.is_admin) {
      showMessage(t('products.deleted'), 'success')
      router.push('/data/products')
    } else {
      showMessage(t('products.deleteProposalSubmitted'), 'info')
    }
  } catch (e: any) {
    showMessage(e.response?.data?.detail || e.message || t('products.deleteFailed'), 'error')
  } finally {
    deleting.value = false
  }
}

// 跳转到原料详情
const goToIngredient = () => {
  const ingId = overlaidIngredientId.value
  if (ingId) {
    router.push(`/data/ingredients/${ingId}`)
  }
}

// 返回
const goBack = () => {
  router.back()
}



const formatNutritionValue = (value: any, unit: string) => {
  const num = parseFloat(value) || 0
  return `${formatNumber(num, localeStore.effectiveFormatLocale, { maximumFractionDigits: 1 })} ${unit}`
}

// 显示消息
const showMessage = (message: string, color: string = 'success') => {
  snackbar.value = { show: true, message, color }
}

// 地区变化后仅刷新最新价字段，避免整页 loading 闪烁
const reloadLatestPrice = async () => {
  try {
    const response = await api.get(`/products/entity/${productId.value}`)
    if (product.value) {
      product.value.latest_price = response.latest_price
      product.value.latest_price_unit = response.latest_price_unit
      product.value.latest_price_date = response.latest_price_date
    }
  } catch (e) {
    console.error('Failed to refresh latest price', e)
  }
}

// 地区变化：刷新最新价、各商家价与价格趋势

// 监听分页变化
watch(pricePage, loadPriceRecords)

// 初始化
onMounted(() => {
  loadData()
  loadMerchants()
  loadFavorites()
  loadCurrencies().then((list) => { priceCurrencies.value = list }).catch(() => {})
})
</script>

<style scoped>
.cursor-pointer {
  cursor: pointer;
}

.font-family-monospace {
  font-family: monospace;
}

/* 营养成分表格样式 */
.nutrition-header {
  background: rgb(var(--v-theme-surface-variant));
  font-weight: 500;
}

.nutrition-row:hover {
  background: rgba(var(--v-theme-primary), 0.04);
}

/* 营养编辑表格 — 四列精确网格 */
.nutrition-edit-table {
  display: grid;
  grid-template-columns: 1fr 144px 144px 36px;
  gap: 2px;
}
.nutrition-edit-table.header-row {
  background: rgb(var(--v-theme-surface-variant));
  font-weight: 500;
}
.nutrition-edit-table > div {
  min-width: 0;
}

/* 营养编辑表格紧凑输入框 */
.nutrition-edit-input :deep(.v-field) {
  font-size: 0.8125rem;
  min-height: 32px;
  padding: 0 8px;
}
.nutrition-edit-input :deep(.v-field__input) {
  min-height: 30px;
  padding-top: 2px;
  padding-bottom: 2px;
}
.nutrition-edit-input :deep(.v-field.v-field--outlined) {
  border-radius: 6px;
}

/* 数量输入框右对齐 */
.text-end.nutrition-edit-input :deep(input) {
  text-align: end;
}

/* === 商家价格横向列表 === */
.merchant-price-list {
  display: flex;
  gap: 8px;
  overflow-x: auto;
  padding: 10px 2px 4px 2px;
  scrollbar-width: thin;
}

.merchant-price-item {
  flex: 0 0 auto;
  min-width: 100px;
  max-width: 140px;
  padding: 8px 12px;
  border-radius: 8px;
  background: rgba(var(--v-theme-on-surface), 0.04);
  text-align: center;
  position: relative;
  transition: background-color 0.2s;
}

.merchant-price-item:hover {
  background: rgba(var(--v-theme-on-surface), 0.08);
}

.merchant-price-lowest {
  background: rgba(var(--v-theme-success), 0.08);
  border: 1px solid rgba(var(--v-theme-success), 0.3);
}

.merchant-price-lowest:hover {
  background: rgba(var(--v-theme-success), 0.12);
}

/* 陈旧记录（超过 30 天）：置灰弱化，排在列表最后 */
.merchant-price-stale {
  opacity: 0.5;
  filter: grayscale(1);
}

.merchant-price-name {
  font-size: 0.75rem;
  color: rgba(var(--v-theme-on-surface), var(--v-medium-emphasis-opacity));
  margin-bottom: 4px;
}

.merchant-price-value {
  font-size: 0.95rem;
}

.merchant-price-date {
  font-size: 0.65rem;
  color: rgba(var(--v-theme-on-surface), var(--v-disabled-opacity));
  margin-top: 2px;
}

.merchant-price-badge {
  position: absolute;
  top: -8px;
  inset-inline-end: -4px;
}

/* === 响应式布局 === */

/* 移动端：flex 纵向堆叠 + CSS order 保持原顺序 */
.product-layout {
  display: flex;
  flex-direction: column;
}

.product-layout > .grid-item,
.group-mid-left > .grid-item,
.group-mid-right > .grid-item {
  margin: 16px;
}

/* 移动端：Group 2 容器透明化，子元素直接参与父 flex 流 */
.group-mid-wrapper {
  display: contents;
}
.group-mid-left, .group-mid-right {
  display: contents;
}

/* 移动端顺序（保持原模板顺序） */
.item-basic-info { order: 1; }
.item-latest-price { order: 2; }
.item-price-trend { order: 3; }
.item-price-records { order: 4; }
.item-nutrition { order: 5; }
.item-units { order: 6; }

/* 桌面端：CSS Grid + Flexbox 混合布局 */
@media (min-width: 960px) {
  .product-layout {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 16px;
    padding: 16px;
  }

  .product-layout > .grid-item {
    margin: 0 !important;
  }

  /* Group 1: 基本信息 | 最新价格（行对齐） */
  .item-basic-info { grid-column: 1; grid-row: 1; }
  .item-latest-price { grid-column: 2; grid-row: 1; }

  /* Group 2: 单位与密度 | 价格趋势（行不对齐，独立高度） */
  .group-mid-wrapper {
    display: flex;
    grid-column: 1 / -1;
    grid-row: 2;
    gap: 16px;
    align-items: flex-start;
  }
  .group-mid-left, .group-mid-right {
    display: flex;
    flex-direction: column;
    flex: 1;
    min-width: 0;
    gap: 16px;
  }
  .group-mid-left > .grid-item,
  .group-mid-right > .grid-item {
    margin: 0 !important;
  }

  /* Group 3: 营养成分 | 价格记录（行对齐） */
  .item-nutrition { grid-column: 1; grid-row: 3; }
  .item-price-records { grid-column: 2; grid-row: 3; }
}
</style>
