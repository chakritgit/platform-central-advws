{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="bg-slate-50 min-h-screen">
    <div class="w-full mx-auto px-4 sm:px-6 lg:px-8 py-6 lg:py-8">
        <div class="mb-6">
            <a href="/sysadmin/tenants" class="inline-flex items-center gap-2 text-sm font-medium text-slate-500 hover:text-slate-700 transition-colors">
                <i class="fas fa-arrow-left text-xs"></i>
                {{ t('sysadmin.tenants.back') }}
            </a>

            <div class="mt-4 flex flex-col lg:flex-row lg:items-start lg:justify-between gap-4">
                <div class="min-w-0">
                    <div class="flex flex-wrap items-center gap-3">
                        <h1 class="text-2xl sm:text-3xl font-bold tracking-tight text-slate-900 notosan">
                            {% if mode == 'edit' %}{{ tenant['name']|escape }}{% else %}{{ t('sysadmin.tenants.new') }}{% endif %}
                        </h1>
                        {% if mode == 'edit' %}
                            {% if tenant['status'] == 'active' %}
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-green-200 bg-green-50 px-2.5 py-1 text-xs font-medium text-green-700">
                                <span class="h-1.5 w-1.5 rounded-full bg-green-500"></span>
                                {{ t('sysadmin.tenants.status_active') }}
                            </span>
                            {% else %}
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-red-200 bg-red-50 px-2.5 py-1 text-xs font-medium text-red-700">
                                <span class="h-1.5 w-1.5 rounded-full bg-red-500"></span>
                                {{ t('sysadmin.tenants.status_suspended') }}
                            </span>
                            {% endif %}
                            {% if tenant['plan'] is not empty %}
                            <span class="inline-flex items-center rounded-full border border-blue-200 bg-blue-50 px-2.5 py-1 text-xs font-medium text-blue-700">
                                {{ tenant['plan']|escape }}
                            </span>
                            {% endif %}
                        {% endif %}
                    </div>
                    <p class="text-sm text-slate-500 mt-2 max-w-2xl">
                        {% if mode == 'edit' %}{{ t('sysadmin.tenants.edit_subtitle') }}{% else %}{{ t('sysadmin.tenants.create_subtitle') }}{% endif %}
                    </p>
                </div>
            </div>
        </div>

        <div class="{% if mode == 'edit' %}grid grid-cols-1 xl:grid-cols-3 gap-6 items-start{% else %}max-w-4xl mx-auto{% endif %}">
            {% if mode == 'edit' %}
            <aside class="order-first xl:order-2 xl:col-span-1 xl:sticky xl:top-24">
                <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden">
                    <div class="px-5 py-4 border-b border-slate-100 flex items-center gap-2">
                        <i class="fas fa-circle-info text-slate-400"></i>
                        <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.tenants.overview') }}</h2>
                    </div>

                    <div class="px-5 py-5 space-y-5">
                        <dl class="space-y-3 text-sm">
                            <div class="flex items-start justify-between gap-4">
                                <dt class="text-slate-500">{{ t('common.status') }}</dt>
                                <dd>
                                    {% if tenant['status'] == 'active' %}
                                    <span class="inline-flex items-center gap-1.5 rounded-full bg-green-100 px-2.5 py-0.5 text-xs font-medium text-green-800">
                                        <span class="h-1.5 w-1.5 rounded-full bg-green-500"></span>
                                        {{ t('sysadmin.tenants.status_active') }}
                                    </span>
                                    {% else %}
                                    <span class="inline-flex items-center gap-1.5 rounded-full bg-red-100 px-2.5 py-0.5 text-xs font-medium text-red-800">
                                        <span class="h-1.5 w-1.5 rounded-full bg-red-500"></span>
                                        {{ t('sysadmin.tenants.status_suspended') }}
                                    </span>
                                    {% endif %}
                                </dd>
                            </div>
                            <div class="flex items-start justify-between gap-4">
                                <dt class="text-slate-500">{{ t('sysadmin.tenants.plan') }}</dt>
                                <dd class="font-medium text-slate-800 text-right">
                                    {% if tenant['plan'] is not empty %}{{ tenant['plan']|escape }}{% else %}{{ t('common.none') }}{% endif %}
                                </dd>
                            </div>
                            <div class="flex items-start justify-between gap-4">
                                <dt class="text-slate-500">{{ t('sysadmin.tenants.slug') }}</dt>
                                <dd class="font-mono text-xs text-slate-700 text-right break-all">{{ tenant['slug']|escape }}</dd>
                            </div>
                            <div class="flex items-start justify-between gap-4">
                                <dt class="text-slate-500">{{ t('sysadmin.tenants.billing_email') }}</dt>
                                <dd class="text-slate-700 text-right break-all">
                                    {% if tenant['billing_email'] is not empty %}{{ tenant['billing_email']|escape }}{% else %}{{ t('common.none') }}{% endif %}
                                </dd>
                            </div>
                            <div class="flex items-start justify-between gap-4">
                                <dt class="text-slate-500">{{ t('sysadmin.system_logs.created_at') }}</dt>
                                <dd class="text-slate-700 text-right whitespace-nowrap">{{ tenant['created_at']|escape }}</dd>
                            </div>
                        </dl>

                        <div class="grid grid-cols-3 gap-2">
                            <div class="rounded-xl border border-slate-200 bg-slate-50 px-3 py-3 text-center">
                                <div class="text-lg font-semibold text-slate-900">{{ tenantStats['companies_count'] }}</div>
                                <div class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.tenants.companies') }}</div>
                            </div>
                            <div class="rounded-xl border border-slate-200 bg-slate-50 px-3 py-3 text-center">
                                <div class="text-lg font-semibold text-slate-900">{{ tenantStats['users_count'] }}</div>
                                <div class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.tenants.users') }}</div>
                            </div>
                            <div class="rounded-xl border border-slate-200 bg-slate-50 px-3 py-3 text-center">
                                <div class="text-lg font-semibold text-slate-900">{{ syncSummary['total'] }}</div>
                                <div class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.tenants.links') }}</div>
                            </div>
                        </div>

                        <div class="pt-4 border-t border-slate-100">
                            <h3 class="text-sm font-semibold text-slate-800 notosan mb-3">{{ t('sysadmin.tenants.sync_health') }}</h3>
                            <div class="grid grid-cols-2 gap-2 text-xs">
                                <div class="rounded-lg border border-slate-200 bg-white px-3 py-2">
                                    <div class="font-semibold text-slate-900">{{ syncSummary['total'] }}</div>
                                    <div class="text-slate-500 mt-0.5">{{ t('sysadmin.links.summary_total') }}</div>
                                </div>
                                <div class="rounded-lg border border-green-200 bg-green-50 px-3 py-2">
                                    <div class="font-semibold text-green-800">{{ syncSummary['synced'] }}</div>
                                    <div class="text-green-700 mt-0.5">{{ t('sysadmin.links.status_synced') }}</div>
                                </div>
                                <div class="rounded-lg border border-amber-200 bg-amber-50 px-3 py-2">
                                    <div class="font-semibold text-amber-800">{{ syncSummary['pending'] }}</div>
                                    <div class="text-amber-700 mt-0.5">{{ t('sysadmin.links.status_pending') }}</div>
                                </div>
                                {% if syncSummary['failed'] > 0 %}
                                <div class="rounded-lg border border-red-300 bg-red-50 px-3 py-2">
                                    <div class="font-semibold text-red-800">{{ syncSummary['failed'] }}</div>
                                    <div class="text-red-700 mt-0.5">{{ t('sysadmin.links.status_failed') }}</div>
                                </div>
                                {% else %}
                                <div class="rounded-lg border border-slate-200 bg-white px-3 py-2">
                                    <div class="font-semibold text-slate-700">0</div>
                                    <div class="text-slate-500 mt-0.5">{{ t('sysadmin.links.status_failed') }}</div>
                                </div>
                                {% endif %}
                            </div>
                            {% if syncSummary['metadata'] > 0 or syncSummary['unlinked'] > 0 %}
                            <div class="mt-3 space-y-1 text-xs text-slate-500">
                                {% if syncSummary['metadata'] > 0 %}
                                <div class="flex items-center justify-between">
                                    <span>{{ t('sysadmin.links.status_metadata') }}</span>
                                    <span class="font-medium text-slate-700">{{ syncSummary['metadata'] }}</span>
                                </div>
                                {% endif %}
                                {% if syncSummary['unlinked'] > 0 %}
                                <div class="flex items-center justify-between">
                                    <span>{{ t('sysadmin.links.status_unlinked') }}</span>
                                    <span class="font-medium text-slate-700">{{ syncSummary['unlinked'] }}</span>
                                </div>
                                {% endif %}
                            </div>
                            {% endif %}
                        </div>

                        <div class="pt-4 border-t border-slate-100">
                            <h3 class="text-sm font-semibold text-slate-800 notosan mb-3">{{ t('sysadmin.tenants.identity') }}</h3>
                            <label for="tenant-public-id" class="block text-xs font-medium text-slate-600 mb-1.5">{{ t('sysadmin.tenants.public_id') }}</label>
                            <div class="flex gap-2">
                                <input type="text" id="tenant-public-id" value="{{ tenant['public_id']|escape }}" readonly
                                    class="w-full min-w-0 px-3 py-2 border border-slate-200 rounded-lg bg-slate-50 text-slate-600 font-mono text-xs">
                                <button type="button" id="copy-public-id" title="{{ t('sysadmin.tenants.copy_public_id') }}" aria-label="{{ t('sysadmin.tenants.copy_public_id') }}"
                                    class="shrink-0 inline-flex items-center justify-center w-10 rounded-lg border border-slate-200 text-slate-500 hover:text-slate-700 hover:bg-slate-50 transition-colors">
                                    <i class="fas fa-copy"></i>
                                </button>
                            </div>
                            <p id="copy-public-id-status" class="sr-only" aria-live="polite"
                                data-success-text="{{ t('sysadmin.tenants.copy_success') }}"
                                data-error-text="{{ t('sysadmin.tenants.copy_failed') }}"></p>
                            <p class="text-xs text-slate-500 mt-2">{{ t('sysadmin.tenants.public_id_hint') }}</p>
                        </div>
                    </div>
                </div>
            </aside>
            {% endif %}

            <div class="{% if mode == 'edit' %}order-2 xl:order-1 xl:col-span-2{% endif %} min-w-0 space-y-6">
                <form id="tenant-form" method="POST"
                    action="{% if mode == 'edit' %}/sysadmin/tenants/update/{{ tenant['id']|escape }}{% else %}/sysadmin/tenants/store{% endif %}"
                    class="space-y-6">

                    <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden">
                        <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-center gap-3">
                            <div class="flex h-9 w-9 items-center justify-center rounded-lg bg-blue-50 text-blue-600">
                                <i class="fas fa-building"></i>
                            </div>
                            <div>
                                <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.tenants.details') }}</h2>
                                <p class="text-xs text-slate-500 mt-0.5">
                                    {% if mode == 'edit' %}{{ t('sysadmin.tenants.edit_subtitle') }}{% else %}{{ t('sysadmin.tenants.create_subtitle') }}{% endif %}
                                </p>
                            </div>
                        </div>

                        <div class="px-5 sm:px-6 py-6 grid grid-cols-1 md:grid-cols-2 gap-5">
                            <div>
                                <label for="name" class="block text-sm font-medium text-slate-700 mb-1.5 notosan">
                                    {{ t('sysadmin.tenants.name') }}
                                    <span class="text-red-500" aria-hidden="true">*</span>
                                    <span class="sr-only">{{ t('common.required') }}</span>
                                </label>
                                <input type="text" id="name" name="name" required maxlength="255"
                                    value="{% if mode == 'edit' %}{{ tenant['name']|escape }}{% endif %}"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg text-sm text-slate-900 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none transition-shadow"
                                    placeholder="{{ t('sysadmin.tenants.name_placeholder') }}">
                            </div>

                            <div>
                                <label for="slug" class="block text-sm font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.tenants.slug') }}</label>
                                <input type="text" id="slug" name="slug" maxlength="255" pattern="[A-Za-z0-9_-]+"
                                    value="{% if mode == 'edit' %}{{ tenant['slug']|escape }}{% endif %}"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg font-mono text-sm text-slate-900 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none transition-shadow"
                                    placeholder="{{ t('sysadmin.tenants.slug_placeholder') }}"
                                    aria-describedby="slug-hint{% if mode == 'create' %} slug-auto-hint{% endif %}">
                                <p id="slug-hint" class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.tenants.slug_hint') }}</p>
                                {% if mode == 'create' %}
                                <p id="slug-auto-hint" class="text-xs text-blue-600 mt-1">{{ t('sysadmin.tenants.slug_auto_hint') }}</p>
                                {% endif %}
                            </div>

                            <div>
                                <label for="status" class="block text-sm font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.tenants.status') }}</label>
                                <select id="status" name="status"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg text-sm text-slate-900 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none bg-white transition-shadow"
                                    aria-describedby="status-hint">
                                    <option value="active" {% if mode == 'create' or tenant['status'] == 'active' %}selected{% endif %}>{{ t('sysadmin.tenants.status_active') }}</option>
                                    <option value="suspended" {% if mode == 'edit' and tenant['status'] == 'suspended' %}selected{% endif %}>{{ t('sysadmin.tenants.status_suspended') }}</option>
                                </select>
                                <p id="status-hint" class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.tenants.status_hint') }}</p>
                            </div>

                            <div>
                                <label for="plan" class="block text-sm font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.tenants.plan') }}</label>
                                <input type="text" id="plan" name="plan" maxlength="50"
                                    value="{% if mode == 'edit' %}{{ tenant['plan']|escape }}{% endif %}"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg text-sm text-slate-900 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none transition-shadow"
                                    placeholder="{{ t('sysadmin.tenants.plan_placeholder') }}">
                            </div>

                            <div class="md:col-span-2">
                                <label for="billing_email" class="block text-sm font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.tenants.billing_email') }}</label>
                                <input type="email" id="billing_email" name="billing_email" maxlength="255"
                                    value="{% if mode == 'edit' %}{{ tenant['billing_email']|escape }}{% endif %}"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg text-sm text-slate-900 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none transition-shadow"
                                    placeholder="{{ t('sysadmin.tenants.billing_email_placeholder') }}">
                            </div>
                        </div>
                    </div>

                    {% if mode == 'create' %}
                    <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden">
                        <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-center gap-3">
                            <div class="flex h-9 w-9 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600">
                                <i class="fas fa-satellite-dish"></i>
                            </div>
                            <div>
                                <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.links.provision_title') }}</h2>
                                <p class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.links.provision_select_hint') }}</p>
                            </div>
                        </div>

                        <div class="px-5 sm:px-6 py-5">
                            <p class="text-sm text-slate-600 mb-4">{{ t('sysadmin.links.provision_hint') }}</p>
                            <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                {% for system in systems %}
                                <div class="system-card rounded-xl border border-slate-200 bg-white transition-all hover:border-slate-300 hover:shadow-sm">
                                    <label class="flex items-start gap-3 px-4 py-4 cursor-pointer">
                                        <input type="checkbox" name="systems[]" value="{{ system|escape }}"
                                            class="link-system-check mt-1 h-4 w-4 rounded border-slate-300 text-blue-600 focus:ring-blue-500">
                                        <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-slate-100 text-slate-500">
                                            <i class="fas fa-satellite-dish text-sm"></i>
                                        </span>
                                        <span class="min-w-0 flex-1">
                                            <span class="block font-mono text-sm font-semibold text-slate-900">{{ system|escape }}</span>
                                            <span class="mt-1 block text-xs leading-5 text-slate-500">{{ t('sysadmin.links.remote_id_blank_hint') }}</span>
                                        </span>
                                    </label>
                                    <div class="system-card-inputs hidden px-4 pb-4 pt-4 border-t border-slate-100 space-y-3">
                                        <div>
                                            <label for="link-remote-id-{{ system|escape }}" class="block text-xs font-medium text-slate-600 mb-1">{{ t('sysadmin.links.remote_public_id') }}</label>
                                            <input type="text" id="link-remote-id-{{ system|escape }}" name="link_remote_ids[{{ system|escape }}]" maxlength="64" disabled
                                                class="link-remote-id w-full h-10 px-3 border border-slate-300 rounded-lg font-mono text-xs disabled:bg-slate-50 disabled:text-slate-400 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                                                placeholder="{{ t('sysadmin.links.remote_id_default_hint') }}">
                                        </div>
                                        <div>
                                            <label for="link-remote-name-{{ system|escape }}" class="block text-xs font-medium text-slate-600 mb-1">{{ t('sysadmin.links.remote_name') }}</label>
                                            <input type="text" id="link-remote-name-{{ system|escape }}" name="link_remote_names[{{ system|escape }}]" maxlength="255" disabled
                                                class="link-remote-name w-full h-10 px-3 border border-slate-300 rounded-lg text-xs disabled:bg-slate-50 disabled:text-slate-400 focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none"
                                                placeholder="{{ t('sysadmin.links.remote_name_placeholder') }}">
                                        </div>
                                    </div>
                                </div>
                                {% endfor %}
                            </div>
                        </div>
                    </div>
                    {% endif %}

                    <div class="sm:sticky bottom-4 z-20 bg-white/95 backdrop-blur rounded-2xl shadow-lg shadow-slate-200/70 border border-slate-200 px-4 sm:px-5 py-4">
                        <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
                            <div class="min-w-0 flex-1">
                                {% if mode == 'edit' %}
                                <p class="text-xs text-slate-500 flex items-start gap-2">
                                    <i class="fas fa-arrows-rotate mt-0.5 text-slate-400"></i>
                                    <span>{{ t('sysadmin.tenants.save_sync_hint') }}</span>
                                </p>
                                {% endif %}
                            </div>
                            <div class="flex flex-col sm:flex-row sm:items-center sm:justify-end gap-2 sm:gap-3">
                                <a href="/sysadmin/tenants" class="px-4 py-2 text-center text-sm font-medium text-slate-600 hover:text-slate-800 transition-colors">
                                    {{ t('common.cancel') }}
                                </a>
                                <button type="submit" id="tenant-submit"
                                    class="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-5 py-2.5 text-white bg-blue-600 rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm shadow-sm disabled:opacity-70 disabled:cursor-not-allowed">
                                    <span id="tenant-submit-spinner" class="hidden">
                                        <i class="fas fa-circle-notch fa-spin"></i>
                                    </span>
                                    {% if mode == 'edit' %}
                                    <span id="tenant-submit-icon">
                                        <i class="fas fa-save"></i>
                                    </span>
                                    <span>{{ t('common.save') }}</span>
                                    {% else %}
                                    <span id="tenant-submit-icon">
                                        <i class="fas fa-plus"></i>
                                    </span>
                                    <span>{{ t('common.create') }}</span>
                                    {% endif %}
                                </button>
                            </div>
                        </div>
                    </div>
                </form>

                {% if mode == 'edit' %}
                <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden">
                    <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-start gap-3">
                        <div class="flex h-9 w-9 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600">
                            <i class="fas fa-link"></i>
                        </div>
                        <div>
                            <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.links.title') }}</h2>
                            <p class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.links.subtitle') }}</p>
                        </div>
                    </div>

                    {% if links|length > 0 %}
                    <div class="px-5 sm:px-6 py-4 border-b border-slate-100 bg-slate-50/70">
                        <div class="flex flex-wrap gap-2 text-xs">
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-2.5 py-1 font-medium text-slate-700">
                                <span class="h-1.5 w-1.5 rounded-full bg-slate-400"></span>
                                {{ syncSummary['total'] }} {{ t('sysadmin.links.summary_total') }}
                            </span>
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-green-200 bg-green-50 px-2.5 py-1 font-medium text-green-700">
                                <span class="h-1.5 w-1.5 rounded-full bg-green-500"></span>
                                {{ syncSummary['synced'] }} {{ t('sysadmin.links.status_synced') }}
                            </span>
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-amber-200 bg-amber-50 px-2.5 py-1 font-medium text-amber-700">
                                <span class="h-1.5 w-1.5 rounded-full bg-amber-500"></span>
                                {{ syncSummary['pending'] }} {{ t('sysadmin.links.status_pending') }}
                            </span>
                            {% if syncSummary['failed'] > 0 %}
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-red-200 bg-red-50 px-2.5 py-1 font-medium text-red-700">
                                <span class="h-1.5 w-1.5 rounded-full bg-red-500"></span>
                                {{ syncSummary['failed'] }} {{ t('sysadmin.links.status_failed') }}
                            </span>
                            {% else %}
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-2.5 py-1 font-medium text-slate-500">
                                <span class="h-1.5 w-1.5 rounded-full bg-slate-300"></span>
                                0 {{ t('sysadmin.links.status_failed') }}
                            </span>
                            {% endif %}
                        </div>
                    </div>

                    <div class="overflow-x-auto">
                        <table class="w-full text-left text-sm">
                            <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                                <tr>
                                    <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.links.system') }} / {{ t('sysadmin.links.remote_public_id') }}</th>
                                    <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.links.remote_name') }}</th>
                                    <th class="px-5 sm:px-6 py-3 text-center">{{ t('sysadmin.links.sync_status') }}</th>
                                    <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.links.last_synced_at') }}</th>
                                    <th class="px-5 sm:px-6 py-3 text-right">{{ t('common.actions') }}</th>
                                </tr>
                            </thead>
                            <tbody class="divide-y divide-slate-100">
                                {% for link in links %}
                                <tr class="hover:bg-slate-50/80 transition-colors">
                                    <td class="px-5 sm:px-6 py-4">
                                        <div class="flex items-start gap-2">
                                            <span class="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-slate-100 text-slate-500">
                                                {% if systemTypes[link['system']] == 'metadata' %}
                                                <i class="fas fa-database text-xs"></i>
                                                {% else %}
                                                <i class="fas fa-satellite-dish text-xs"></i>
                                                {% endif %}
                                            </span>
                                            <div class="min-w-0">
                                                <div class="font-medium text-slate-900 font-mono text-xs">{{ link['system']|escape }}</div>
                                                <div class="mt-1 text-slate-500 font-mono text-xs break-all">{{ (link['remote_public_id'] is not empty ? link['remote_public_id'] : '—')|escape }}</div>
                                            </div>
                                        </div>
                                    </td>
                                    <td class="px-5 sm:px-6 py-4 text-slate-600">{{ link['remote_name']|escape }}</td>
                                    <td class="px-5 sm:px-6 py-4 text-center">
                                        {% if link['sync_status'] == 'synced' %}
                                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800"><i class="fas fa-check-circle"></i>{{ t('sysadmin.links.status_synced') }}</span>
                                        {% elseif link['sync_status'] == 'failed' %}
                                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-red-100 text-red-800" title="{{ link['last_error']|escape }}"><i class="fas fa-times-circle"></i>{{ t('sysadmin.links.status_failed') }}</span>
                                        {% elseif link['sync_status'] == 'metadata' %}
                                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-indigo-100 text-indigo-800"><i class="fas fa-database"></i>{{ t('sysadmin.links.status_metadata') }}</span>
                                        {% elseif link['sync_status'] == 'unlinked' %}
                                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-slate-100 text-slate-700"><i class="fas fa-unlink"></i>{{ t('sysadmin.links.status_unlinked') }}</span>
                                        {% else %}
                                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-amber-100 text-amber-800"><i class="fas fa-clock"></i>{{ t('sysadmin.links.status_pending') }}</span>
                                        {% endif %}
                                    </td>
                                    <td class="px-5 sm:px-6 py-4 text-slate-500 text-xs whitespace-nowrap">{{ (link['last_synced_at'] is not empty ? link['last_synced_at'] : '—')|escape }}</td>
                                    <td class="px-5 sm:px-6 py-4 text-right whitespace-nowrap">
                                        <div class="inline-flex items-center gap-1">
                                            {% if link['sync_status'] != 'metadata' %}
                                            <form action="/sysadmin/tenants/{{ tenant['id']|escape }}/links/sync/{{ link['id']|escape }}" method="POST" class="inline">
                                                <button type="submit"
                                                    class="inline-flex items-center gap-1 text-sky-600 hover:text-sky-800 text-sm font-medium px-2 py-1 rounded-lg hover:bg-sky-50 transition">
                                                    <i class="fas fa-sync-alt"></i>{{ t('sysadmin.links.sync_now') }}
                                                </button>
                                            </form>
                                            {% endif %}
                                            <form action="/sysadmin/tenants/{{ tenant['id']|escape }}/links/delete/{{ link['id']|escape }}" method="POST"
                                                class="inline js-confirm-form"
                                                data-confirm-title="{{ t('sysadmin.links.confirm_delete_title') }}"
                                                data-confirm-body="{{ t('sysadmin.links.confirm_delete_body') }}">
                                                <button type="submit"
                                                    class="inline-flex items-center gap-1 text-red-600 hover:text-red-800 text-sm font-medium px-2 py-1 rounded-lg hover:bg-red-50 transition">
                                                    <i class="fas fa-trash-alt"></i>{{ t('common.delete') }}
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                                {% if link['sync_status'] == 'failed' and link['last_error'] is not empty %}
                                <tr class="bg-red-50/70">
                                    <td colspan="5" class="px-5 sm:px-6 py-3">
                                        <details>
                                            <summary class="cursor-pointer text-xs font-medium text-red-700 hover:text-red-800">
                                                {{ t('sysadmin.links.details') }}
                                            </summary>
                                            <pre class="mt-2 whitespace-pre-wrap font-mono text-xs leading-5 text-red-700 bg-white/70 border border-red-100 rounded-lg p-3">{{ link['last_error']|escape }}</pre>
                                        </details>
                                    </td>
                                </tr>
                                {% endif %}
                                {% endfor %}
                            </tbody>
                        </table>
                    </div>
                    {% else %}
                    <div class="p-10 text-center">
                        <div class="w-14 h-14 rounded-full bg-slate-100 flex items-center justify-center mx-auto mb-4">
                            <i class="fas fa-satellite-dish text-slate-400 text-xl"></i>
                        </div>
                        <p class="text-sm font-medium text-slate-700">{{ t('sysadmin.links.no_links') }}</p>
                        <p class="text-xs text-slate-500 mt-1">{{ t('sysadmin.links.add_form_hint') }}</p>
                    </div>
                    {% endif %}

                    {% if availableSystems|length > 0 %}
                    <form method="POST" action="/sysadmin/tenants/{{ tenant['id']|escape }}/links/store"
                        class="px-5 sm:px-6 py-5 border-t border-slate-100 bg-slate-50/60">
                        <div class="mb-4 flex items-start gap-2 text-xs text-slate-500">
                            <i class="fas fa-circle-info mt-0.5 text-slate-400"></i>
                            <p>{{ t('sysadmin.links.add_form_hint') }}</p>
                        </div>
                        <div class="grid grid-cols-1 md:grid-cols-2 2xl:grid-cols-4 gap-4 items-end">
                            <div>
                                <label for="add-link-system" class="block text-xs font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.links.system') }}</label>
                                <select name="system" id="add-link-system" required
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm bg-white">
                                    {% for system in availableSystems %}
                                    <option value="{{ system|escape }}" data-system-type="{{ systemTypes[system]|escape }}">{{ system|escape }}</option>
                                    {% endfor %}
                                </select>
                            </div>
                            <div>
                                <label for="add-link-remote-id" class="block text-xs font-medium text-slate-700 mb-1.5 notosan">
                                    {{ t('sysadmin.links.remote_public_id') }}
                                    <span id="add-link-remote-required" class="hidden text-red-500" aria-hidden="true">*</span>
                                </label>
                                <input type="text" name="remote_public_id" id="add-link-remote-id" maxlength="64"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none font-mono text-sm bg-white"
                                    placeholder="{{ t('sysadmin.links.remote_id_default_hint') }}"
                                    aria-describedby="add-link-remote-help">
                                <p id="add-link-remote-help" class="text-xs text-slate-500 mt-1.5"
                                    data-satellite-text="{{ t('sysadmin.links.remote_id_blank_hint') }}"
                                    data-metadata-text="{{ t('sysadmin.links.metadata_requires_id') }}">
                                    {{ t('sysadmin.links.remote_id_blank_hint') }}
                                </p>
                            </div>
                            <div>
                                <label for="add-link-remote-name" class="block text-xs font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.links.remote_name') }}</label>
                                <input type="text" name="remote_name" id="add-link-remote-name" maxlength="255"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm bg-white"
                                    placeholder="{{ t('sysadmin.links.remote_name_placeholder') }}">
                            </div>
                            <div>
                                <button type="submit"
                                    class="w-full h-10 inline-flex items-center justify-center gap-2 px-4 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors font-medium text-sm shadow-sm">
                                    <i class="fas fa-link"></i>{{ t('sysadmin.links.add') }}
                                </button>
                            </div>
                        </div>
                    </form>
                    {% else %}
                    <div class="px-5 sm:px-6 py-4 border-t border-slate-100 bg-slate-50/60 text-sm text-slate-500 flex items-center gap-2">
                        <i class="fas fa-check-circle text-green-500"></i>
                        {{ t('sysadmin.links.all_linked') }}
                    </div>
                    {% endif %}
                </div>

                {# ============ SSO users (Stage 3 — plan 06 D10) ============ #}
                <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden">
                    <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-start gap-3">
                        <div class="flex h-9 w-9 items-center justify-center rounded-lg bg-emerald-50 text-emerald-600">
                            <i class="fas fa-key"></i>
                        </div>
                        <div class="flex-1 min-w-0">
                            <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.sso_users.title') }}</h2>
                            <p class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.sso_users.subtitle') }}</p>
                        </div>
                        {% if not ssoZitadelLinked %}
                        <form method="POST" action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-onboard">
                            <button type="submit"
                                class="inline-flex items-center gap-2 px-4 py-2 bg-emerald-600 text-white rounded-lg hover:bg-emerald-700 transition-colors font-medium text-sm shadow-sm">
                                <i class="fas fa-bolt"></i>{{ t('sysadmin.sso_users.provision_org') }}
                            </button>
                        </form>
                        {% endif %}
                        {% if ssoPendingInvites is defined and ssoPendingInvites > 0 %}
                        <form method="POST" action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/invite-pending"
                            class="js-confirm-form"
                            data-confirm-title="{{ t('sysadmin.sso_users.confirm_invite_title') }}"
                            data-confirm-body="{{ ssoPendingInvites }} {{ t('sysadmin.sso_users.confirm_invite_body') }}">
                            <button type="submit"
                                class="inline-flex items-center gap-2 px-4 py-2 bg-sky-600 text-white rounded-lg hover:bg-sky-700 transition-colors font-medium text-sm shadow-sm">
                                <i class="fas fa-envelope"></i>{{ t('sysadmin.sso_users.invite_pending') }} ({{ ssoPendingInvites }})
                            </button>
                        </form>
                        {% endif %}
                    </div>

                    {% if not ssoZitadelLinked %}
                    <div class="px-5 sm:px-6 py-4 bg-amber-50/70 border-b border-amber-100 text-xs text-amber-800 flex items-start gap-2">
                        <i class="fas fa-triangle-exclamation mt-0.5"></i>
                        <p>{{ t('sysadmin.sso_users.not_linked_hint') }}</p>
                    </div>
                    {% endif %}

                    {% if ssoWarnings|length > 0 %}
                    <div class="px-5 sm:px-6 py-3 bg-amber-50/70 border-b border-amber-100 space-y-1">
                        {% for warning in ssoWarnings %}
                        <div class="text-xs text-amber-800 flex items-start gap-2">
                            <i class="fas fa-triangle-exclamation mt-0.5"></i>
                            <span>{{ warning|escape }}</span>
                        </div>
                        {% endfor %}
                    </div>
                    {% endif %}

                    {% if ssoUsers|length > 0 %}
                    <div class="overflow-x-auto">
                        <table class="w-full text-left text-sm">
                            <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                                <tr>
                                    <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.sso_users.user') }}</th>
                                    <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.sso_users.assignments') }}</th>
                                    <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.sso_users.invited_at') }}</th>
                                    <th class="px-5 sm:px-6 py-3 text-right">{{ t('common.actions') }}</th>
                                </tr>
                            </thead>
                            <tbody class="divide-y divide-slate-100">
                                {% for ssoUser in ssoUsers %}
                                <tr class="hover:bg-slate-50/80 transition-colors">
                                    <td class="px-5 sm:px-6 py-4">
                                        <div class="font-medium text-slate-900">{{ ssoUser['display_name']|escape }}</div>
                                        <div class="text-xs text-slate-500">{{ ssoUser['email']|escape }}</div>
                                        {% if ssoUser['zitadel_user_id'] is not empty %}
                                        <div class="text-xs text-slate-400 font-mono mt-0.5" title="{{ t('sysadmin.sso_users.zitadel_user_id') }}">zid:{{ ssoUser['zitadel_user_id']|escape }}</div>
                                        {% endif %}
                                    </td>
                                    <td class="px-5 sm:px-6 py-4">
                                        <div class="flex flex-wrap gap-1.5">
                                            {% for assignment in ssoUser['assignments'] %}
                                            <span class="inline-flex items-center gap-1 rounded-full border px-2.5 py-1 text-xs font-medium
                                                {% if assignment['sync_status'] == 'synced' %}border-green-200 bg-green-50 text-green-700
                                                {% elseif assignment['sync_status'] == 'failed' %}border-red-200 bg-red-50 text-red-700
                                                {% else %}border-amber-200 bg-amber-50 text-amber-700{% endif %}"
                                                {% if assignment['last_error'] is not empty %}title="{{ assignment['last_error']|escape }}"{% endif %}>
                                                <span class="h-1.5 w-1.5 rounded-full
                                                    {% if assignment['sync_status'] == 'synced' %}bg-green-500
                                                    {% elseif assignment['sync_status'] == 'failed' %}bg-red-500
                                                    {% else %}bg-amber-500{% endif %}"></span>
                                                {{ assignment['system']|escape }}: {{ assignment['role']|escape }}
                                                <a href="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/{{ assignment['id']|escape }}/diagnose"
                                                    class="ml-0.5 inline-flex items-center justify-center rounded-full p-0.5 hover:bg-white/70 transition-colors"
                                                    title="{{ t('sysadmin.sso_users.diagnose') }}" aria-label="{{ t('sysadmin.sso_users.diagnose') }}">
                                                    <i class="fas fa-stethoscope"></i>
                                                </a>
                                            </span>
                                            {% endfor %}
                                        </div>
                                    </td>
                                    <td class="px-5 sm:px-6 py-4 text-slate-500 text-xs whitespace-nowrap">
                                        {{ (ssoUser['invited_at'] is not empty ? ssoUser['invited_at'] : '—')|escape }}
                                    </td>
                                    <td class="px-5 sm:px-6 py-4 text-right whitespace-nowrap">
                                        <div class="inline-flex items-center gap-1">
                                            {% if ssoUser['has_failed'] %}
                                            <form action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/retry" method="POST" class="inline">
                                                <input type="hidden" name="email" value="{{ ssoUser['email']|escape }}">
                                                <button type="submit"
                                                    class="inline-flex items-center gap-1 text-sky-600 hover:text-sky-800 text-sm font-medium px-2 py-1 rounded-lg hover:bg-sky-50 transition">
                                                    <i class="fas fa-sync-alt"></i>{{ t('sysadmin.sso_users.retry') }}
                                                </button>
                                            </form>
                                            {% endif %}
                                            {% if ssoUser['has_synced'] and ssoUser['zitadel_user_id'] is not empty %}
                                            <form action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/invite" method="POST" class="inline">
                                                <input type="hidden" name="email" value="{{ ssoUser['email']|escape }}">
                                                <button type="submit"
                                                    class="inline-flex items-center gap-1 text-violet-600 hover:text-violet-800 text-sm font-medium px-2 py-1 rounded-lg hover:bg-violet-50 transition">
                                                    {% if ssoUser['invited_at'] is not empty %}
                                                    <i class="fas fa-rotate-right"></i>{{ t('sysadmin.sso_users.resend_invite') }}
                                                    {% else %}
                                                    <i class="fas fa-envelope"></i>{{ t('sysadmin.sso_users.invite') }}
                                                    {% endif %}
                                                </button>
                                            </form>
                                            {% endif %}
                                            <form action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/delete" method="POST"
                                                class="inline js-confirm-form"
                                                data-confirm-title="{{ t('sysadmin.sso_users.confirm_delete_title') }}"
                                                data-confirm-body="{{ t('sysadmin.sso_users.confirm_delete_body') }}">
                                                <input type="hidden" name="email" value="{{ ssoUser['email']|escape }}">
                                                <button type="submit"
                                                    class="inline-flex items-center gap-1 text-red-600 hover:text-red-800 text-sm font-medium px-2 py-1 rounded-lg hover:bg-red-50 transition">
                                                    <i class="fas fa-trash-alt"></i>{{ t('common.delete') }}
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                                {% for assignment in ssoUser['assignments'] %}
                                {% if assignment['sync_status'] == 'failed' and assignment['last_error'] is not empty %}
                                <tr class="bg-red-50/70">
                                    <td colspan="4" class="px-5 sm:px-6 py-3">
                                        <details>
                                            <summary class="cursor-pointer text-xs font-medium text-red-700 hover:text-red-800">
                                                {{ assignment['system']|escape }} — {{ t('sysadmin.links.details') }}
                                            </summary>
                                            <pre class="mt-2 whitespace-pre-wrap font-mono text-xs leading-5 text-red-700 bg-white/70 border border-red-100 rounded-lg p-3">{{ assignment['last_error']|escape }}</pre>
                                        </details>
                                    </td>
                                </tr>
                                {% endif %}
                                {% endfor %}
                                {% endfor %}
                            </tbody>
                        </table>
                    </div>
                    {% endif %}
                    {% if ssoUsers|length == 0 and ssoZitadelLinked %}
                    <div class="p-10 text-center">
                        <div class="w-14 h-14 rounded-full bg-slate-100 flex items-center justify-center mx-auto mb-4">
                            <i class="fas fa-user-plus text-slate-400 text-xl"></i>
                        </div>
                        <p class="text-sm font-medium text-slate-700">{{ t('sysadmin.sso_users.no_users') }}</p>
                        <p class="text-xs text-slate-500 mt-1">{{ t('sysadmin.sso_users.add_form_hint') }}</p>
                    </div>
                    {% endif %}

                    {% if ssoLinkedSatellites|length > 0 %}
                    <form method="POST" action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/store"
                        class="px-5 sm:px-6 py-5 border-t border-slate-100 bg-slate-50/60">
                        <div class="mb-4 flex items-start gap-2 text-xs text-slate-500">
                            <i class="fas fa-circle-info mt-0.5 text-slate-400"></i>
                            <p>{{ t('sysadmin.sso_users.add_form_hint') }}</p>
                        </div>
                        <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-4">
                            <div>
                                <label for="sso-email" class="block text-xs font-medium text-slate-700 mb-1.5 notosan">
                                    {{ t('sysadmin.sso_users.email') }} <span class="text-red-500" aria-hidden="true">*</span>
                                </label>
                                <input type="email" name="email" id="sso-email" required maxlength="255"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm bg-white"
                                    placeholder="{{ t('sysadmin.sso_users.email_placeholder') }}">
                            </div>
                            <div>
                                <label for="sso-display-name" class="block text-xs font-medium text-slate-700 mb-1.5 notosan">{{ t('sysadmin.sso_users.display_name') }}</label>
                                <input type="text" name="display_name" id="sso-display-name" maxlength="255"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm bg-white"
                                    placeholder="{{ t('sysadmin.sso_users.display_name_placeholder') }}">
                            </div>
                        </div>
                        <div class="grid grid-cols-1 md:grid-cols-2 2xl:grid-cols-4 gap-4 items-end">
                            {% for system in ssoLinkedSatellites %}
                            <div>
                                <label for="sso-role-{{ system|escape }}" class="block text-xs font-medium text-slate-700 mb-1.5 notosan">
                                    <span class="font-mono">{{ system|escape }}</span> — {{ t('sysadmin.sso_users.role') }}
                                </label>
                                <select name="roles[{{ system|escape }}]" id="sso-role-{{ system|escape }}"
                                    class="w-full h-10 px-3 border border-slate-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-blue-500 outline-none text-sm bg-white">
                                    <option value="">{{ t('sysadmin.sso_users.no_assignment') }}</option>
                                    {% for role in ssoRoles %}
                                    <option value="{{ role|escape }}">{{ role|escape }}</option>
                                    {% endfor %}
                                </select>
                            </div>
                            {% endfor %}
                            <div>
                                <button type="submit"
                                    class="w-full h-10 inline-flex items-center justify-center gap-2 px-4 bg-emerald-600 text-white rounded-lg hover:bg-emerald-700 transition-colors font-medium text-sm shadow-sm">
                                    <i class="fas fa-user-plus"></i>{{ t('sysadmin.sso_users.add') }}
                                </button>
                            </div>
                        </div>
                    </form>
                    {% endif %}
                    {% if ssoLinkedSatellites|length == 0 and ssoZitadelLinked %}
                    <div class="px-5 sm:px-6 py-4 border-t border-slate-100 bg-slate-50/60 text-sm text-slate-500 flex items-center gap-2">
                        <i class="fas fa-circle-info text-slate-400"></i>
                        {{ t('sysadmin.sso_users.no_satellites_hint') }}
                    </div>
                    {% endif %}
                </div>
                {% endif %}
            </div>
        </div>
    </div>
</div>

<div id="confirm-modal" class="hidden fixed inset-0 z-50" role="dialog" aria-modal="true" aria-labelledby="confirm-modal-title" aria-describedby="confirm-modal-body" tabindex="-1">
    <div class="absolute inset-0 bg-slate-900/50" data-confirm-close></div>
    <div class="relative flex min-h-screen items-center justify-center p-4">
        <div class="w-full max-w-md rounded-2xl bg-white shadow-xl border border-slate-200 overflow-hidden">
            <div class="px-6 py-5">
                <div class="flex items-start gap-4">
                    <div class="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-red-50 text-red-600">
                        <i class="fas fa-trash-alt"></i>
                    </div>
                    <div class="min-w-0">
                        <h2 id="confirm-modal-title" class="text-base font-semibold text-slate-900 notosan"></h2>
                        <p id="confirm-modal-body" class="mt-2 text-sm leading-6 text-slate-600"></p>
                    </div>
                </div>
            </div>
            <div class="px-6 py-4 border-t border-slate-100 bg-slate-50 flex items-center justify-end gap-3">
                <button type="button" data-confirm-close
                    class="px-4 py-2 text-sm font-medium text-slate-600 bg-white border border-slate-200 rounded-lg hover:bg-slate-100 transition-colors">
                    {{ t('common.cancel') }}
                </button>
                <button type="button" id="confirm-modal-accept"
                    class="inline-flex items-center gap-2 px-4 py-2 text-sm font-medium text-white bg-red-600 rounded-lg hover:bg-red-700 transition-colors">
                    <i class="fas fa-trash-alt"></i>
                    {{ t('common.delete') }}
                </button>
            </div>
        </div>
    </div>
</div>

<input type="hidden" id="edit-mode-flag" value="{% if mode == 'edit' %}1{% else %}0{% endif %}">

<script>
    function slugify(text) {
        return text
            .toString()
            .normalize('NFD')
            .replace(/[\u0300-\u036f]/g, '')
            .toLowerCase()
            .trim()
            .replace(/[^\w\s-]/g, '')
            .replace(/[\s_-]+/g, '-')
            .replace(/^-+|-+$/g, '');
    }

    document.addEventListener('DOMContentLoaded', function () {
        const nameInput = document.getElementById('name');
        const slugInput = document.getElementById('slug');
        const isEdit = document.getElementById('edit-mode-flag').value === '1';

        if (nameInput && slugInput && !isEdit) {
            nameInput.addEventListener('input', function () {
                if (!slugInput.dataset.manuallyEdited) {
                    slugInput.value = slugify(this.value);
                }
            });

            slugInput.addEventListener('input', function () {
                if (this.value !== slugify(nameInput.value)) {
                    this.dataset.manuallyEdited = 'true';
                }
                if (this.value === '') {
                    delete this.dataset.manuallyEdited;
                }
            });
        }

        document.querySelectorAll('.link-system-check').forEach(function (cb) {
            const card = cb.closest('.system-card');
            const inputs = card.querySelector('.system-card-inputs');
            const toggle = function () {
                inputs.classList.toggle('hidden', !cb.checked);
                card.classList.toggle('border-blue-400', cb.checked);
                card.classList.toggle('ring-2', cb.checked);
                card.classList.toggle('ring-blue-100', cb.checked);
                card.classList.toggle('bg-blue-50/60', cb.checked);
                inputs.querySelectorAll('input').forEach(function (el) { el.disabled = !cb.checked; });
            };
            cb.addEventListener('change', toggle);
            toggle();
        });

        const copyBtn = document.getElementById('copy-public-id');
        if (copyBtn) {
            const input = document.getElementById('tenant-public-id');
            const copyStatus = document.getElementById('copy-public-id-status');
            const icon = copyBtn.querySelector('i');
            let copyTimer = null;

            const showCopyStatus = function (success) {
                if (!copyStatus) return;
                copyStatus.textContent = success ? copyStatus.dataset.successText : copyStatus.dataset.errorText;
                copyStatus.className = success ? 'mt-1 text-xs text-green-600' : 'mt-1 text-xs text-red-600';
                if (copyTimer) window.clearTimeout(copyTimer);
                copyTimer = window.setTimeout(function () {
                    copyStatus.className = 'sr-only';
                    copyStatus.textContent = '';
                }, 2500);
            };

            const markResult = function (success) {
                icon.className = success ? 'fas fa-check text-green-600' : 'fas fa-exclamation-triangle text-red-600';
                showCopyStatus(success);
                window.setTimeout(function () { icon.className = 'fas fa-copy'; }, 1500);
            };

            const fallbackCopy = function () {
                input.focus();
                input.select();
                try {
                    return document.execCommand('copy');
                } catch (e) {
                    return false;
                }
            };

            copyBtn.addEventListener('click', function () {
                if (navigator.clipboard && window.isSecureContext) {
                    navigator.clipboard.writeText(input.value).then(function () {
                        markResult(true);
                    }).catch(function () {
                        markResult(fallbackCopy());
                    });
                    return;
                }
                markResult(fallbackCopy());
            });
        }

        const tenantForm = document.getElementById('tenant-form');
        const submitBtn = document.getElementById('tenant-submit');
        if (tenantForm && submitBtn) {
            tenantForm.addEventListener('submit', function () {
                if (!tenantForm.checkValidity()) return;
                const spinner = document.getElementById('tenant-submit-spinner');
                const icon = document.getElementById('tenant-submit-icon');
                submitBtn.disabled = true;
                if (spinner) spinner.classList.remove('hidden');
                if (icon) icon.classList.add('hidden');
            });
        }

        const addSystemSelect = document.getElementById('add-link-system');
        const addRemoteInput = document.getElementById('add-link-remote-id');
        const addRemoteHelp = document.getElementById('add-link-remote-help');
        const addRemoteRequired = document.getElementById('add-link-remote-required');
        if (addSystemSelect && addRemoteInput && addRemoteHelp && addRemoteRequired) {
            const updateRemoteHelp = function () {
                const option = addSystemSelect.options[addSystemSelect.selectedIndex];
                const isMetadata = option && option.getAttribute('data-system-type') === 'metadata';
                addRemoteInput.required = isMetadata;
                addRemoteHelp.textContent = isMetadata ? addRemoteHelp.dataset.metadataText : addRemoteHelp.dataset.satelliteText;
                addRemoteRequired.classList.toggle('hidden', !isMetadata);
            };
            addSystemSelect.addEventListener('change', updateRemoteHelp);
            updateRemoteHelp();
        }

        const confirmModal = document.getElementById('confirm-modal');
        if (confirmModal) {
            const confirmTitle = document.getElementById('confirm-modal-title');
            const confirmBody = document.getElementById('confirm-modal-body');
            const confirmAccept = document.getElementById('confirm-modal-accept');
            let pendingConfirmForm = null;
            let returnFocusElement = null;

            const openConfirmModal = function (form) {
                pendingConfirmForm = form;
                returnFocusElement = document.activeElement;
                confirmTitle.textContent = form.getAttribute('data-confirm-title') || '';
                confirmBody.textContent = form.getAttribute('data-confirm-body') || '';
                confirmModal.classList.remove('hidden');
                document.body.classList.add('overflow-hidden');
                window.setTimeout(function () { confirmAccept.focus(); }, 0);
            };

            const closeConfirmModal = function (restoreFocus) {
                confirmModal.classList.add('hidden');
                document.body.classList.remove('overflow-hidden');
                pendingConfirmForm = null;
                if (restoreFocus && returnFocusElement && typeof returnFocusElement.focus === 'function') {
                    returnFocusElement.focus();
                }
                returnFocusElement = null;
            };

            document.querySelectorAll('form.js-confirm-form').forEach(function (form) {
                form.addEventListener('submit', function (event) {
                    event.preventDefault();
                    openConfirmModal(form);
                });
            });

            confirmAccept.addEventListener('click', function () {
                const form = pendingConfirmForm;
                closeConfirmModal(false);
                if (form) form.submit();
            });

            confirmModal.querySelectorAll('[data-confirm-close]').forEach(function (el) {
                el.addEventListener('click', function () { closeConfirmModal(true); });
            });

            document.addEventListener('keydown', function (event) {
                if (event.key === 'Escape' && !confirmModal.classList.contains('hidden')) {
                    closeConfirmModal(true);
                }
            });
        }
    });
</script>
{% endblock %}
