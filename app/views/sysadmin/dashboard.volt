{% extends 'layouts/sysadmin.volt' %}

{% block content %}
<div class="container mx-auto px-4 lg:px-8 py-8">
    <div class="mb-6">
        <h1 class="text-2xl font-bold text-slate-900 notosan">{{ t('sysadmin.dashboard.title') }}</h1>
        <p class="text-sm text-slate-500 mt-1 notosan">{{ t('sysadmin.dashboard.subtitle') }}</p>
    </div>

    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4 mb-8">
        <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-5">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-lg bg-blue-50 flex items-center justify-center">
                    <i class="fas fa-sitemap text-blue-600"></i>
                </div>
                <div>
                    <p class="text-2xl font-bold text-slate-900">{{ counts['tenants'] }}</p>
                    <p class="text-xs text-slate-500 notosan">{{ t('sysadmin.dashboard.tenants') }}</p>
                </div>
            </div>
        </div>
        <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-5">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-lg bg-indigo-50 flex items-center justify-center">
                    <i class="fas fa-building text-indigo-600"></i>
                </div>
                <div>
                    <p class="text-2xl font-bold text-slate-900">{{ counts['companies'] }}</p>
                    <p class="text-xs text-slate-500 notosan">{{ t('sysadmin.dashboard.companies') }}</p>
                </div>
            </div>
        </div>
        <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-5">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-lg bg-emerald-50 flex items-center justify-center">
                    <i class="fas fa-users text-emerald-600"></i>
                </div>
                <div>
                    <p class="text-2xl font-bold text-slate-900">{{ counts['admin_users'] }}</p>
                    <p class="text-xs text-slate-500 notosan">{{ t('sysadmin.dashboard.admin_users') }}</p>
                </div>
            </div>
        </div>
        <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-5">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-lg bg-amber-50 flex items-center justify-center">
                    <i class="fas fa-user-shield text-amber-600"></i>
                </div>
                <div>
                    <p class="text-2xl font-bold text-slate-900">{{ counts['super_admins'] }}</p>
                    <p class="text-xs text-slate-500 notosan">{{ t('sysadmin.dashboard.super_admins') }}</p>
                </div>
            </div>
        </div>
        <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-5">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-lg bg-violet-50 flex items-center justify-center">
                    <i class="fas fa-user-tie text-violet-600"></i>
                </div>
                <div>
                    <p class="text-2xl font-bold text-slate-900">{{ counts['tenant_admins'] }}</p>
                    <p class="text-xs text-slate-500 notosan">{{ t('sysadmin.dashboard.tenant_admins') }}</p>
                </div>
            </div>
        </div>
    </div>

    <div class="bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-200 flex items-center justify-between">
            <h2 class="text-lg font-semibold text-slate-900 notosan">{{ t('sysadmin.dashboard.recent_activity') }}</h2>
        </div>
        {% if recentActivity|length > 0 %}
        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 text-slate-700 font-semibold border-b border-slate-200">
                    <tr>
                        <th class="px-6 py-3">{{ t('sysadmin.system_logs.action') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.system_logs.target_table') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.tenants.admin_users') }}</th>
                        <th class="px-6 py-3">{{ t('sysadmin.system_logs.created_at') }}</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    {% for entry in recentActivity %}
                    <tr class="hover:bg-slate-50 transition-colors">
                        <td class="px-6 py-3 text-slate-700">{{ entry['action'] }}</td>
                        <td class="px-6 py-3 text-slate-600 font-mono text-xs">{{ entry['target_table'] }}#{{ entry['target_id'] }}</td>
                        <td class="px-6 py-3 text-slate-600">{{ entry['admin_user_name'] }}</td>
                        <td class="px-6 py-3 text-slate-500">{{ entry['created_at'] }}</td>
                    </tr>
                    {% endfor %}
                </tbody>
            </table>
        </div>
        {% else %}
        <div class="p-8 text-center text-sm text-slate-500">{{ t('sysadmin.system_logs.no_logs') }}</div>
        {% endif %}
    </div>
</div>
{% endblock %}
