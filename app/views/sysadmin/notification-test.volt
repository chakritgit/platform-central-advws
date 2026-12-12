{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
    <div class="mb-8">
        <div class="flex flex-col lg:flex-row lg:items-start lg:justify-between gap-5">
            <div class="flex items-start gap-4">
                <div class="w-12 h-12 rounded-2xl bg-gradient-to-br from-blue-600 to-indigo-600 text-white flex items-center justify-center shadow-sm">
                    <i class="fas fa-bell text-lg"></i>
                </div>
                <div>
                    <div class="flex flex-wrap items-center gap-2">
                        <h1 class="text-2xl sm:text-3xl font-bold tracking-tight text-slate-900 notosan">{{ t('sysadmin.notification_test.title') }}</h1>
                        <span class="inline-flex items-center rounded-full bg-blue-50 border border-blue-200 px-2.5 py-1 text-xs font-semibold text-blue-700">{{ t('sysadmin.notification_test.badge_internal') }}</span>
                    </div>
                    <p class="text-sm text-slate-500 mt-2 max-w-3xl notosan">{{ t('sysadmin.notification_test.subtitle') }}</p>
                </div>
            </div>
            <div class="flex flex-wrap gap-2 lg:justify-end">
                <span class="inline-flex items-center gap-1.5 rounded-full bg-white border border-slate-200 px-3 py-1.5 text-xs font-medium text-slate-600 shadow-sm">
                    <i class="fas fa-inbox text-slate-400"></i>
                    notify.inbound
                </span>
                <span class="inline-flex items-center gap-1.5 rounded-full bg-white border border-slate-200 px-3 py-1.5 text-xs font-medium text-slate-600 shadow-sm">
                    <i class="fas fa-shield-halved text-slate-400"></i>
                    {{ t('sysadmin.notification_test.badge_validation') }}
                </span>
            </div>
        </div>
    </div>

    {% if publishError is not empty %}
    <div class="mb-6 rounded-2xl border border-red-200 bg-red-50 px-5 py-4 flex gap-3">
        <i class="fas fa-circle-xmark text-red-600 mt-1"></i>
        <div>
            <h2 class="font-semibold text-red-900 notosan">{{ t('sysadmin.notification_test.publish_error_title') }}</h2>
            <p class="text-sm text-red-800 mt-1 font-mono break-all">{{ publishError|escape }}</p>
        </div>
    </div>
    {% endif %}

    <div class="grid grid-cols-1 xl:grid-cols-3 gap-6 items-start">
        <form id="notification-test-form" method="POST" action="/sysadmin/notification-test/publish" class="xl:col-span-2 space-y-6" novalidate>
            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-start gap-4">
                    <div class="w-8 h-8 rounded-full bg-blue-600 text-white flex items-center justify-center text-sm font-bold shrink-0">1</div>
                    <div>
                        <h2 class="text-lg font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.step_target') }}</h2>
                        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.notification_test.step_target_desc') }}</p>
                    </div>
                </div>
                <div class="px-5 sm:px-6 py-6 grid grid-cols-1 md:grid-cols-2 gap-5">
                    <div>
                        <label for="central_tenant_id" class="block text-sm font-medium text-slate-700 mb-1.5">
                            {{ t('sysadmin.notification_test.central_tenant') }}
                            <span class="text-red-500">*</span>
                        </label>
                        <select id="central_tenant_id" name="central_tenant_id" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow">
                            <option value="0">{{ t('sysadmin.notification_test.select_tenant') }}</option>
                            {% for tenant in tenants %}
                            <option value="{{ tenant['id'] }}" {% if input['central_tenant_id'] == tenant['id'] %}selected{% endif %}>{{ tenant['name']|escape }} (#{{ tenant['id'] }})</option>
                            {% endfor %}
                        </select>
                    </div>
                    <div>
                        <label for="target_system" class="block text-sm font-medium text-slate-700 mb-1.5">
                            {{ t('sysadmin.notification_test.target_system') }}
                            <span class="text-red-500">*</span>
                        </label>
                        <select id="target_system" name="target_system" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow">
                            {% for system in systems %}
                            <option value="{{ system }}" {% if input['target_system'] == system %}selected{% endif %}>{{ system }}</option>
                            {% endfor %}
                        </select>
                    </div>
                    <div class="md:col-span-2">
                        <div class="flex items-center justify-between gap-3 mb-1.5">
                            <label for="target_tenant_id" class="block text-sm font-medium text-slate-700">
                                {{ t('sysadmin.notification_test.target_tenant') }}
                                <span class="text-red-500">*</span>
                            </label>
                            <span id="target-resolution-badge" class="hidden inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium"></span>
                        </div>
                        <input id="target_tenant_id" name="target_tenant_id" value="{{ input['target_tenant_id']|escape }}" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow" placeholder="{{ t('sysadmin.notification_test.target_tenant_placeholder') }}">
                        <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.target_tenant_hint') }}</p>
                    </div>
                </div>
            </section>

            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-start gap-4">
                    <div class="w-8 h-8 rounded-full bg-blue-600 text-white flex items-center justify-center text-sm font-bold shrink-0">2</div>
                    <div>
                        <h2 class="text-lg font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.step_recipient') }}</h2>
                        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.notification_test.step_recipient_desc') }}</p>
                    </div>
                </div>
                <div class="px-5 sm:px-6 py-6 space-y-5">
                    <div class="rounded-xl border border-blue-100 bg-blue-50 px-4 py-3 flex gap-3">
                        <i class="fas fa-circle-info text-blue-600 mt-0.5"></i>
                        <p class="text-sm text-blue-800 notosan">{{ t('sysadmin.notification_test.recipient_identity_help') }}</p>
                    </div>
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-5">
                        <div>
                            <label for="zitadel_sub" class="block text-sm font-medium text-slate-700 mb-1.5">
                                {{ t('sysadmin.notification_test.zitadel_sub') }}
                                <span class="text-red-500">*</span>
                            </label>
                            <input id="zitadel_sub" name="zitadel_sub" value="{{ input['zitadel_sub']|escape }}" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow" placeholder="403043704102727997">
                            <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.zsub_help') }}</p>
                        </div>
                        <div>
                            <label for="remote_user_id" class="block text-sm font-medium text-slate-700 mb-1.5">
                                {{ t('sysadmin.notification_test.remote_user') }}
                                <span class="text-red-500">*</span>
                            </label>
                            <input id="remote_user_id" name="remote_user_id" value="{{ input['remote_user_id']|escape }}" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow" placeholder="42">
                            <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.remote_user_help') }}</p>
                        </div>
                    </div>
                </div>
            </section>

            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-start gap-4">
                    <div class="w-8 h-8 rounded-full bg-blue-600 text-white flex items-center justify-center text-sm font-bold shrink-0">3</div>
                    <div>
                        <h2 class="text-lg font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.step_message') }}</h2>
                        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.notification_test.step_message_desc') }}</p>
                    </div>
                </div>
                <div class="px-5 sm:px-6 py-6 space-y-5">
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-5">
                        <div>
                            <label for="template_code" class="block text-sm font-medium text-slate-700 mb-1.5">
                                {{ t('sysadmin.notification_test.template_code') }}
                                <span class="text-red-500">*</span>
                            </label>
                            <input id="template_code" name="template_code" value="{{ input['template_code']|escape }}" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow">
                            <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.template_help') }}</p>
                        </div>
                        <div>
                            <label for="category" class="block text-sm font-medium text-slate-700 mb-1.5">
                                {{ t('sysadmin.notification_test.category') }}
                                <span class="text-red-500">*</span>
                            </label>
                            <input id="category" name="category" value="{{ input['category']|escape }}" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow">
                        </div>
                        <div class="md:col-span-2">
                            <label for="external_ref_id" class="block text-sm font-medium text-slate-700 mb-1.5">{{ t('sysadmin.notification_test.external_ref') }}</label>
                            <input id="external_ref_id" name="external_ref_id" value="{{ input['external_ref_id']|escape }}" class="w-full h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow">
                            <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.external_ref_help') }}</p>
                        </div>
                    </div>
                    <div>
                        <div class="flex items-center justify-between gap-3 mb-1.5">
                            <label for="vars_json" class="block text-sm font-medium text-slate-700">{{ t('sysadmin.notification_test.vars_json') }}</label>
                            <span id="vars-json-status" class="text-xs font-medium"></span>
                        </div>
                        <textarea id="vars_json" name="vars_json" rows="5" class="w-full px-3 py-2 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow" spellcheck="false">{{ input['vars_json']|escape }}</textarea>
                        <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.vars_help') }}</p>
                    </div>
                </div>
            </section>

            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-start gap-4">
                    <div class="w-8 h-8 rounded-full bg-blue-600 text-white flex items-center justify-center text-sm font-bold shrink-0">4</div>
                    <div>
                        <h2 class="text-lg font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.step_delivery') }}</h2>
                        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.notification_test.step_delivery_desc') }}</p>
                    </div>
                </div>
                <div class="px-5 sm:px-6 py-6">
                    <div class="rounded-xl border border-amber-200 bg-amber-50 px-4 py-3 flex gap-3 mb-5">
                        <i class="fas fa-triangle-exclamation text-amber-600 mt-0.5"></i>
                        <p class="text-sm text-amber-800 notosan">{{ t('sysadmin.notification_test.idempotency_warning') }}</p>
                    </div>
                    <label for="idempotency_key" class="block text-sm font-medium text-slate-700 mb-1.5">
                        {{ t('sysadmin.notification_test.idempotency_key') }}
                        <span class="text-red-500">*</span>
                    </label>
                    <div class="flex flex-col sm:flex-row gap-2">
                        <input id="idempotency_key" name="idempotency_key" value="{{ input['idempotency_key']|escape }}" class="flex-1 h-10 px-3 border border-slate-300 rounded-lg bg-white font-mono text-sm text-slate-900 placeholder-slate-400 focus:outline-hidden focus:ring-2 focus:ring-blue-500 focus:border-blue-500 transition-shadow">
                        <button type="button" id="regenerate-key" class="h-10 inline-flex items-center justify-center gap-2 rounded-lg border border-slate-300 bg-white px-4 text-sm font-medium text-slate-700 hover:bg-slate-50 transition-colors">
                            <i class="fas fa-rotate"></i>
                            {{ t('sysadmin.notification_test.regenerate_key') }}
                        </button>
                        <button type="button" data-copy-target="idempotency_key" class="copy-button h-10 inline-flex items-center justify-center gap-2 rounded-lg border border-slate-300 bg-white px-4 text-sm font-medium text-slate-700 hover:bg-slate-50 transition-colors">
                            <i class="fas fa-copy"></i>
                            {{ t('sysadmin.notification_test.copy') }}
                        </button>
                    </div>
                    <p class="text-xs text-slate-500 mt-1.5">{{ t('sysadmin.notification_test.idempotency_hint') }}</p>
                </div>
            </section>

            <section class="bg-slate-950 rounded-2xl border border-slate-800 shadow-sm overflow-hidden">
                <div class="px-6 py-5 border-b border-slate-800 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
                    <div>
                        <h2 class="text-lg font-semibold text-white notosan">{{ t('sysadmin.notification_test.review_title') }}</h2>
                        <p class="text-sm text-slate-400 mt-1 notosan">{{ t('sysadmin.notification_test.review_desc') }}</p>
                    </div>
                    <button type="button" id="copy-envelope" class="inline-flex items-center justify-center gap-2 rounded-xl border border-slate-700 bg-slate-900 px-4 py-2 text-sm font-medium text-slate-200 hover:bg-slate-800">
                        <i class="fas fa-copy"></i>
                        {{ t('sysadmin.notification_test.copy_envelope') }}
                    </button>
                </div>
                <pre id="envelope-preview" class="p-6 text-xs leading-6 text-slate-100 overflow-x-auto min-h-64"></pre>
            </section>

            <div class="sticky bottom-4 z-30">
                <div class="rounded-2xl border border-slate-200 bg-white/95 backdrop-blur shadow-xl px-4 py-3 flex flex-col md:flex-row md:items-center gap-3">
                    <div id="form-readiness" class="flex-1 text-sm font-medium text-slate-600 notosan"></div>
                    <div class="flex flex-wrap items-center gap-2 justify-end">
                        <a href="/sysadmin/notification-test" class="inline-flex items-center justify-center rounded-xl px-4 py-2 text-sm font-medium text-slate-600 hover:bg-slate-100">{{ t('sysadmin.notification_test.reset') }}</a>
                        <button type="submit" id="publish-button" class="inline-flex items-center justify-center gap-2 rounded-xl bg-blue-600 px-5 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-blue-700 disabled:cursor-not-allowed disabled:bg-slate-300">
                            <i class="fas fa-paper-plane"></i>
                            {{ t('sysadmin.notification_test.publish') }}
                        </button>
                    </div>
                </div>
            </div>
        </form>

        <aside class="space-y-6 xl:sticky xl:top-24">
            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 py-4 border-b border-slate-100 flex items-center gap-2">
                    <i class="fas fa-route text-blue-600"></i>
                    <h2 class="font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.context_title') }}</h2>
                </div>
                <div id="resolved-context" class="p-5"></div>
                <details class="border-t border-slate-100 px-5 py-4">
                    <summary class="cursor-pointer text-sm font-medium text-slate-700 notosan">{{ t('sysadmin.notification_test.link_hints') }}</summary>
                    <div class="space-y-2 max-h-52 overflow-y-auto text-xs mt-3">
                        {% for link in links %}
                        <div class="rounded-lg border border-slate-200 px-3 py-2">
                            <div class="font-semibold text-slate-800">tenant {{ link['tenant_id'] }} · {{ link['system']|escape }}</div>
                            <div class="font-mono text-slate-600 break-all">{{ link['remote_public_id']|escape }}</div>
                        </div>
                        {% endfor %}
                    </div>
                </details>
            </section>

            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 py-4 border-b border-slate-100 flex items-center gap-2">
                    <i class="fas fa-list-check text-emerald-600"></i>
                    <div>
                        <h2 class="font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.preflight_title') }}</h2>
                        <p class="text-xs text-slate-500 notosan">{{ t('sysadmin.notification_test.preflight_desc') }}</p>
                    </div>
                </div>
                <ul id="preflight-list" class="p-5 space-y-3 text-sm"></ul>
            </section>

            {% if result is not empty %}
            <section class="bg-emerald-50 rounded-2xl border border-emerald-200 shadow-sm overflow-hidden">
                <div class="px-5 py-4 border-b border-emerald-100 flex items-center gap-2">
                    <i class="fas fa-circle-check text-emerald-600"></i>
                    <h2 class="font-semibold text-emerald-900 notosan">{{ t('sysadmin.notification_test.published_title') }}</h2>
                </div>
                <div class="p-5 space-y-3 text-sm text-emerald-900">
                    <div class="flex justify-between gap-4"><span class="text-emerald-700">{{ t('sysadmin.notification_test.payload_size') }}</span><span class="font-mono font-semibold">{{ result['bytes'] }} bytes</span></div>
                    <div class="flex justify-between gap-4"><span class="text-emerald-700">{{ t('sysadmin.notification_test.published_at') }}</span><span class="font-mono text-xs">{{ result['published_at']|escape }}</span></div>
                    <div><span class="text-emerald-700 block mb-1">{{ t('sysadmin.notification_test.idempotency_key') }}</span><code class="block rounded-lg bg-white/70 px-3 py-2 text-xs break-all">{{ result['idempotency_key']|escape }}</code></div>
                    <div><span class="text-emerald-700 block mb-1">{{ t('sysadmin.notification_test.recipient') }}</span><code class="block rounded-lg bg-white/70 px-3 py-2 text-xs break-all">{{ result['recipient_sub']|escape }}</code></div>
                    <div>
                        <span class="text-emerald-700 block mb-1">{{ t('sysadmin.notification_test.verification_sql') }}</span>
                        <pre class="rounded-lg bg-white/70 px-3 py-2 text-xs whitespace-pre-wrap break-all">{{ result['verification_sql']|escape }}</pre>
                    </div>
                </div>
            </section>
            {% endif %}

            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">
                <div class="px-5 py-4 border-b border-slate-100 flex items-center gap-2">
                    <i class="fas fa-clipboard-check text-indigo-600"></i>
                    <h2 class="font-semibold text-slate-900 notosan">{{ t('sysadmin.notification_test.verification_title') }}</h2>
                </div>
                <ol class="p-5 space-y-3 text-sm text-slate-600 list-decimal list-inside notosan">
                    <li>{{ t('sysadmin.notification_test.verification_step_1') }}</li>
                    <li>{{ t('sysadmin.notification_test.verification_step_2') }}</li>
                    <li>{{ t('sysadmin.notification_test.verification_step_3') }}</li>
                </ol>
            </section>

            <section class="bg-amber-50 rounded-2xl border border-amber-200 shadow-sm overflow-hidden">
                <div class="px-5 py-4 border-b border-amber-100 flex items-center justify-between gap-3">
                    <div class="flex items-center gap-2">
                        <i class="fas fa-database text-amber-600"></i>
                        <h2 class="font-semibold text-amber-900 notosan">{{ t('sysadmin.notification_test.template_requirement') }}</h2>
                    </div>
                    <button type="button" id="copy-template-sql" class="inline-flex items-center gap-1.5 rounded-lg border border-amber-300 bg-white/70 px-2.5 py-1.5 text-xs font-medium text-amber-800 hover:bg-white">
                        <i class="fas fa-copy"></i>
                        {{ t('sysadmin.notification_test.copy') }}
                    </button>
                </div>
                <div class="p-5">
                    <p class="text-sm text-amber-800 mb-3 notosan">{{ t('sysadmin.notification_test.template_requirement_desc') }}</p>
                    <pre id="template-sql" class="text-xs bg-white/80 rounded-xl p-3 overflow-x-auto border border-amber-100">INSERT INTO notification_templates
  (template_code, locale, subject, body, default_ttl_seconds)
VALUES
  ('test.simple', 'en', 'Test &#123;&#123;name&#125;&#125;', 'Body &#123;&#123;name&#125;&#125;', NULL)
ON DUPLICATE KEY UPDATE
  subject = VALUES(subject), body = VALUES(body);</pre>
                </div>
            </section>
        </aside>
    </div>
</div>

<script type="application/json" id="notification-test-links">{{ linkMapJson }}</script>
<script type="application/json" id="notification-test-i18n">{{ jsI18nJson }}</script>
<script>
(function () {
    const links = JSON.parse(document.getElementById('notification-test-links').textContent || '{}');
    const i18n = JSON.parse(document.getElementById('notification-test-i18n').textContent || '{}');
    const fields = {
        tenant: document.getElementById('central_tenant_id'),
        system: document.getElementById('target_system'),
        targetTenant: document.getElementById('target_tenant_id'),
        sub: document.getElementById('zitadel_sub'),
        remoteUser: document.getElementById('remote_user_id'),
        template: document.getElementById('template_code'),
        category: document.getElementById('category'),
        externalRef: document.getElementById('external_ref_id'),
        vars: document.getElementById('vars_json'),
        key: document.getElementById('idempotency_key')
    };
    const form = document.getElementById('notification-test-form');
    const preview = document.getElementById('envelope-preview');
    const readiness = document.getElementById('form-readiness');
    const publishButton = document.getElementById('publish-button');
    const context = document.getElementById('resolved-context');
    const preflight = document.getElementById('preflight-list');
    const resolutionBadge = document.getElementById('target-resolution-badge');
    const varsStatus = document.getElementById('vars-json-status');
    let targetTenantTouched = fields.targetTenant.value.trim() !== '';

    function esc(value) {
        return String(value).replace(/[&<>'"]/g, function (ch) {
            return {'&':'&amp;','<':'&lt;','>':'&gt;',"'":'&#039;','"':'&quot;'}[ch];
        });
    }

    function linkKey() {
        return fields.tenant.value + ':' + fields.system.value;
    }

    function selectedLink() {
        return links[linkKey()] || null;
    }

    function parseVars() {
        const raw = fields.vars.value.trim();
        if (raw === '') return {ok: true, value: {name: 'Platform Central'}, message: i18n.defaultVars};
        try {
            const parsed = JSON.parse(raw);
            if (!parsed || Array.isArray(parsed) || typeof parsed !== 'object') {
                return {ok: false, value: null, message: i18n.jsonObjectRequired};
            }
            return {ok: true, value: parsed, message: i18n.validJson};
        } catch (e) {
            return {ok: false, value: null, message: e.message};
        }
    }

    function envelope() {
        const vars = parseVars();
        return {
            idempotency_key: fields.key.value.trim(),
            central_tenant_id: parseInt(fields.tenant.value || '0', 10),
            source_system: 'platform-central',
            target_system: fields.system.value,
            target_tenant_id: fields.targetTenant.value.trim(),
            external_ref_id: fields.externalRef.value.trim() || 'MANUAL-TEST',
            category: fields.category.value.trim(),
            task_type: 'ORDINARY',
            template_code: fields.template.value.trim(),
            vars: vars.ok ? vars.value : {},
            ttl_seconds: null,
            allow_reply: false,
            recipients: [{
                zitadel_sub: fields.sub.value.trim(),
                remote_user_id: fields.remoteUser.value.trim()
            }]
        };
    }

    function checks() {
        const vars = parseVars();
        const link = selectedLink();
        const tokenPattern = /^[A-Za-z0-9_.-]+$/;
        return [
            {key: 'tenant', label: i18n.checkTenant, ok: parseInt(fields.tenant.value || '0', 10) > 0},
            {key: 'link', label: i18n.checkLink, ok: !!link || fields.targetTenant.value.trim() !== '', warning: !link && fields.targetTenant.value.trim() !== ''},
            {key: 'targetTenant', label: i18n.checkTargetTenant, ok: fields.targetTenant.value.trim() !== ''},
            {key: 'sub', label: i18n.checkSub, ok: /^[0-9]+$/.test(fields.sub.value.trim())},
            {key: 'remoteUser', label: i18n.checkRemoteUser, ok: fields.remoteUser.value.trim() !== ''},
            {key: 'template', label: i18n.checkTemplate, ok: tokenPattern.test(fields.template.value.trim()) && tokenPattern.test(fields.category.value.trim())},
            {key: 'vars', label: i18n.checkVars, ok: vars.ok, detail: vars.message},
            {key: 'key', label: i18n.checkKey, ok: fields.key.value.trim() !== ''}
        ];
    }

    function renderContext() {
        const tenantOption = fields.tenant.options[fields.tenant.selectedIndex];
        const link = selectedLink();
        if (parseInt(fields.tenant.value || '0', 10) <= 0) {
            context.innerHTML = '<div class="rounded-xl border border-dashed border-slate-300 bg-slate-50 px-4 py-5 text-sm text-slate-500 text-center notosan">' + esc(i18n.contextEmpty) + '</div>';
            resolutionBadge.className = 'hidden';
            return;
        }
        const linkHtml = link
            ? '<div class="rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3"><div class="text-xs font-semibold uppercase tracking-wide text-emerald-700 mb-1">' + esc(i18n.linkResolved) + '</div><div class="font-mono text-sm text-emerald-900 break-all">' + esc(link.remote_public_id) + '</div>' + (link.remote_name ? '<div class="text-xs text-emerald-700 mt-1">' + esc(link.remote_name) + '</div>' : '') + '</div>'
            : '<div class="rounded-xl border border-amber-200 bg-amber-50 px-4 py-3"><div class="text-xs font-semibold uppercase tracking-wide text-amber-700 mb-1">' + esc(i18n.linkMissing) + '</div><div class="text-sm text-amber-800 notosan">' + esc(i18n.linkMissingHelp) + '</div></div>';
        context.innerHTML = '<dl class="space-y-3 text-sm">'
            + '<div class="flex justify-between gap-4"><dt class="text-slate-500">' + esc(i18n.contextTenant) + '</dt><dd class="font-medium text-slate-900 text-right">' + esc(tenantOption ? tenantOption.text : fields.tenant.value) + '</dd></div>'
            + '<div class="flex justify-between gap-4"><dt class="text-slate-500">' + esc(i18n.contextSystem) + '</dt><dd class="font-mono font-medium text-slate-900">' + esc(fields.system.value) + '</dd></div>'
            + '</dl><div class="mt-4">' + linkHtml + '</div>';

        resolutionBadge.classList.remove('hidden');
        const manualOverride = link && targetTenantTouched && fields.targetTenant.value.trim() !== '' && fields.targetTenant.value.trim() !== link.remote_public_id;
        if (link && !manualOverride) {
            resolutionBadge.className = 'inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium bg-emerald-50 text-emerald-700 border border-emerald-200';
            resolutionBadge.innerHTML = '<i class="fas fa-link"></i> ' + esc(i18n.autoResolved);
        } else if (manualOverride) {
            resolutionBadge.className = 'inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium bg-blue-50 text-blue-700 border border-blue-200';
            resolutionBadge.innerHTML = '<i class="fas fa-pen"></i> ' + esc(i18n.manualOverride);
        } else {
            resolutionBadge.className = 'inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-medium bg-amber-50 text-amber-700 border border-amber-200';
            resolutionBadge.innerHTML = '<i class="fas fa-triangle-exclamation"></i> ' + esc(i18n.manualRequired);
        }
    }

    function renderPreflight(items) {
        preflight.innerHTML = items.map(function (item) {
            const state = item.ok ? 'ok' : (item.warning ? 'warning' : 'error');
            const icon = state === 'ok' ? 'fa-circle-check text-emerald-500' : (state === 'warning' ? 'fa-triangle-exclamation text-amber-500' : 'fa-circle-xmark text-red-500');
            const detail = item.detail ? '<div class="text-xs text-slate-500 mt-0.5 break-words">' + esc(item.detail) + '</div>' : '';
            return '<li class="flex gap-3"><i class="fas ' + icon + ' mt-1"></i><div><div class="font-medium text-slate-700 notosan">' + esc(item.label) + '</div>' + detail + '</div></li>';
        }).join('');
    }

    function update() {
        if (!targetTenantTouched) {
            const link = selectedLink();
            fields.targetTenant.value = link ? link.remote_public_id : '';
        }
        const vars = parseVars();
        varsStatus.textContent = vars.ok ? vars.message : vars.message;
        varsStatus.className = 'text-xs font-medium ' + (vars.ok ? 'text-emerald-600' : 'text-red-600');
        preview.textContent = JSON.stringify(envelope(), null, 2);
        const items = checks();
        renderContext();
        renderPreflight(items);
        const valid = items.every(function (item) { return item.ok; });
        publishButton.disabled = !valid;
        readiness.className = 'flex-1 text-sm font-medium notosan ' + (valid ? 'text-emerald-700' : 'text-slate-600');
        readiness.innerHTML = valid
            ? '<i class="fas fa-circle-check mr-1"></i> ' + esc(i18n.ready)
            : '<i class="fas fa-circle-info mr-1"></i> ' + esc(i18n.notReady);
    }

    function copyText(text, button) {
        const done = function () {
            const original = button.innerHTML;
            button.innerHTML = '<i class="fas fa-check"></i> ' + esc(i18n.copied);
            setTimeout(function () { button.innerHTML = original; }, 1400);
        };
        if (navigator.clipboard && window.isSecureContext) {
            navigator.clipboard.writeText(text).then(done).catch(function () { window.prompt(i18n.copyFailed, text); });
        } else {
            window.prompt(i18n.copyFailed, text);
        }
    }

    fields.targetTenant.addEventListener('input', function () {
        targetTenantTouched = true;
        update();
    });
    [fields.tenant, fields.system].forEach(function (field) {
        field.addEventListener('change', function () {
            targetTenantTouched = false;
            update();
        });
    });
    [fields.sub, fields.remoteUser, fields.template, fields.category, fields.externalRef, fields.vars, fields.key].forEach(function (field) {
        field.addEventListener('input', update);
    });

    document.getElementById('regenerate-key').addEventListener('click', function () {
        const random = new Uint32Array(2);
        window.crypto.getRandomValues(random);
        const stamp = new Date().toISOString().replace(/[-:T]/g, '').slice(0, 14);
        fields.key.value = 'manual-test:' + stamp + ':' + random[0].toString(16).padStart(8, '0') + random[1].toString(16).padStart(8, '0');
        update();
    });

    document.getElementById('copy-envelope').addEventListener('click', function () {
        copyText(preview.textContent, this);
    });
    document.getElementById('copy-template-sql').addEventListener('click', function () {
        copyText(document.getElementById('template-sql').textContent, this);
    });
    document.querySelectorAll('.copy-button').forEach(function (button) {
        button.addEventListener('click', function () {
            const target = document.getElementById(button.getAttribute('data-copy-target'));
            copyText(target.value || target.textContent, button);
        });
    });

    form.addEventListener('submit', function (event) {
        update();
        if (publishButton.disabled) {
            event.preventDefault();
            readiness.innerHTML = '<i class="fas fa-circle-xmark mr-1"></i> ' + esc(i18n.validationErrors);
            readiness.className = 'flex-1 text-sm font-medium text-red-700 notosan';
        }
    });

    update();
})();
</script>
{% endblock %}
