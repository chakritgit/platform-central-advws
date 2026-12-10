{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="bg-slate-50 min-h-screen">
    <div class="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-6 lg:py-8">
        <div class="mb-6">
            <a href="/sysadmin/tenants/edit/{{ tenant['id']|escape }}" class="inline-flex items-center gap-2 text-sm font-medium text-slate-500 hover:text-slate-700 transition-colors">
                <i class="fas fa-arrow-left text-xs"></i>
                {{ t('sysadmin.sso_users.back_to_tenant') }}
            </a>

            <div class="mt-4 flex flex-col lg:flex-row lg:items-start lg:justify-between gap-4">
                <div class="min-w-0">
                    <h1 class="text-2xl sm:text-3xl font-bold tracking-tight text-slate-900 notosan">
                        {{ t('sysadmin.sso_users.diagnosis_title') }}
                    </h1>
                    <p class="text-sm text-slate-500 mt-2 max-w-3xl">
                        {{ t('sysadmin.sso_users.diagnosis_subtitle') }}
                    </p>
                </div>
                <form method="POST" action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/{{ ssoRow['id']|escape }}/repair" class="shrink-0">
                    <button type="submit"
                        class="inline-flex items-center gap-2 px-4 py-2 bg-emerald-600 text-white rounded-lg hover:bg-emerald-700 transition-colors font-medium text-sm shadow-sm">
                        <i class="fas fa-wrench"></i> {{ t('sysadmin.sso_users.run_repair') }}
                    </button>
                </form>
            </div>
        </div>

        <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden mb-6">
            <div class="px-5 sm:px-6 py-5 grid grid-cols-1 md:grid-cols-2 gap-4 text-sm">
                <div>
                    <div class="text-xs font-medium uppercase tracking-wide text-slate-400">{{ t('sysadmin.tenants.name') }}</div>
                    <div class="mt-1 font-medium text-slate-900">{{ tenant['name']|escape }}</div>
                </div>
                <div>
                    <div class="text-xs font-medium uppercase tracking-wide text-slate-400">{{ t('sysadmin.sso_users.user') }}</div>
                    <div class="mt-1 font-medium text-slate-900">{{ ssoRow['display_name']|escape }}</div>
                    <div class="text-xs text-slate-500">{{ ssoRow['email']|escape }}</div>
                </div>
                <div>
                    <div class="text-xs font-medium uppercase tracking-wide text-slate-400">{{ t('sysadmin.sso_users.assignments') }}</div>
                    <div class="mt-1 font-mono text-sm text-slate-900">{{ ssoRow['system']|escape }}: {{ ssoRow['role']|escape }}</div>
                </div>
                <div>
                    <div class="text-xs font-medium uppercase tracking-wide text-slate-400">{{ t('sysadmin.sso_users.mirror_status') }}</div>
                    <div class="mt-1 font-medium text-slate-900">{{ ssoRow['sync_status']|escape }}</div>
                </div>
            </div>
        </div>

        {% if diagnosis['ok'] %}
        <div class="mb-6 rounded-2xl border border-green-200 bg-green-50 px-5 py-4 text-sm text-green-800 flex items-start gap-3">
            <i class="fas fa-circle-check mt-0.5"></i>
            <div>
                <div class="font-semibold">{{ t('sysadmin.sso_users.all_passed') }}</div>
                <div class="mt-1 text-green-700">{{ t('sysadmin.sso_users.repair_hint') }}</div>
            </div>
        </div>
        {% endif %}
        {% if not diagnosis['ok'] %}
        <div class="mb-6 rounded-2xl border border-amber-200 bg-amber-50 px-5 py-4 text-sm text-amber-800 flex items-start gap-3">
            <i class="fas fa-triangle-exclamation mt-0.5"></i>
            <div>
                <div class="font-semibold">{{ t('sysadmin.sso_users.issues_found') }}</div>
                <div class="mt-1">{{ t('sysadmin.sso_users.repair_hint') }}</div>
            </div>
        </div>
        {% endif %}

        {% if projectFlagsFailed %}
        <div class="mb-6 rounded-2xl border border-red-200 bg-white shadow-sm overflow-hidden">
            <div class="px-5 sm:px-6 py-5 flex flex-col md:flex-row md:items-start md:justify-between gap-4">
                <div class="flex items-start gap-3 min-w-0">
                    <div class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-red-50 text-red-600">
                        <i class="fas fa-flag"></i>
                    </div>
                    <div class="min-w-0">
                        <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.sso_users.project_repair_title') }}</h2>
                        <p class="mt-1 text-sm text-slate-600">{{ t('sysadmin.sso_users.project_repair_body', ['system': ssoRow['system']]) }}</p>
                        <p class="mt-2 text-sm font-medium text-red-700">{{ t('sysadmin.sso_users.project_repair_warning') }}</p>
                    </div>
                </div>
                <form method="POST" action="/sysadmin/tenants/{{ tenant['id']|escape }}/sso-users/{{ ssoRow['id']|escape }}/repair-project-flags" class="shrink-0"
                    onsubmit="return confirm(<?= $projectRepairConfirmJs ?>);">
                    <button type="submit"
                        class="inline-flex items-center gap-2 px-4 py-2 bg-red-600 text-white rounded-lg hover:bg-red-700 transition-colors font-medium text-sm shadow-sm">
                        <i class="fas fa-screwdriver-wrench"></i> {{ t('sysadmin.sso_users.project_repair_button') }}
                    </button>
                </form>
            </div>
        </div>
        {% endif %}

        <div class="bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden">
            <div class="px-5 sm:px-6 py-4 border-b border-slate-100 flex items-center gap-3">
                <div class="flex h-9 w-9 items-center justify-center rounded-lg bg-sky-50 text-sky-600">
                    <i class="fas fa-stethoscope"></i>
                </div>
                <div>
                    <h2 class="text-base font-semibold text-slate-900 notosan">{{ t('sysadmin.sso_users.checks') }}</h2>
                    <p class="text-xs text-slate-500 mt-0.5">{{ t('sysadmin.sso_users.checks_subtitle') }}</p>
                </div>
            </div>
            <div class="overflow-x-auto">
                <table class="w-full text-left text-sm">
                    <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                        <tr>
                            <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.sso_users.check') }}</th>
                            <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.sso_users.result') }}</th>
                            <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.links.details') }}</th>
                            <th class="px-5 sm:px-6 py-3">{{ t('sysadmin.sso_users.repairable') }}</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100">
                        {% for check in diagnosis['checks'] %}
                        <tr class="align-top">
                            <td class="px-5 sm:px-6 py-4 font-mono text-xs text-slate-700">{{ check['key']|escape }}</td>
                            <td class="px-5 sm:px-6 py-4 whitespace-nowrap">
                                {% if check['status'] == 'pass' %}
                                <span class="inline-flex items-center gap-1.5 rounded-full border border-green-200 bg-green-50 px-2.5 py-1 text-xs font-medium text-green-700">
                                    <span class="h-1.5 w-1.5 rounded-full bg-green-500"></span>{{ t('sysadmin.sso_users.pass') }}
                                </span>
                                {% endif %}
                                {% if check['status'] == 'warn' %}
                                <span class="inline-flex items-center gap-1.5 rounded-full border border-amber-200 bg-amber-50 px-2.5 py-1 text-xs font-medium text-amber-700">
                                    <span class="h-1.5 w-1.5 rounded-full bg-amber-500"></span>{{ t('sysadmin.sso_users.warn') }}
                                </span>
                                {% endif %}
                                {% if check['status'] == 'fail' %}
                                <span class="inline-flex items-center gap-1.5 rounded-full border border-red-200 bg-red-50 px-2.5 py-1 text-xs font-medium text-red-700">
                                    <span class="h-1.5 w-1.5 rounded-full bg-red-500"></span>{{ t('sysadmin.sso_users.fail') }}
                                </span>
                                {% endif %}
                            </td>
                            <td class="px-5 sm:px-6 py-4 text-slate-600">{{ check['message']|escape }}</td>
                            <td class="px-5 sm:px-6 py-4 text-xs">
                                {% if check['repairable'] %}
                                <span class="font-medium text-emerald-700">{{ t('sysadmin.sso_users.repairable_yes') }}</span>
                                {% endif %}
                                {% if not check['repairable'] %}
                                <span class="text-slate-500">{{ t('sysadmin.sso_users.repairable_no') }}</span>
                                {% endif %}
                            </td>
                        </tr>
                        {% endfor %}
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>
{% endblock %}
