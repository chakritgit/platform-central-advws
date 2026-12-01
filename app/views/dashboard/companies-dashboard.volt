{% extends 'layouts/admin.volt' %}

{% block content %}
<main class="flex-1">
    <div class="container mx-auto px-4 lg:px-8 py-8">
        <div class="mb-6">
            <h1 class="text-2xl font-bold text-slate-900 notosan">{{ currentCompany.name }} {{ t('dashboard.title') }}</h1>
            <p class="text-sm text-slate-500 mt-1 notosan">{{ t('company.dashboard.subtitle') }}</p>
        </div>

        <div class="bg-white rounded-xl border border-slate-200 shadow-sm p-6">
            <dl class="grid grid-cols-1 md:grid-cols-3 gap-6">
                <div>
                    <dt class="text-xs text-slate-500 font-medium uppercase tracking-wide">{{ t('common.name') }}</dt>
                    <dd class="mt-1 text-sm font-semibold text-slate-900">{{ currentCompany.name }}</dd>
                </div>
                <div>
                    <dt class="text-xs text-slate-500 font-medium uppercase tracking-wide">{{ t('company.list.slug') }}</dt>
                    <dd class="mt-1 text-sm font-semibold text-slate-900 font-mono">{{ currentCompany.slug }}</dd>
                </div>
                <div>
                    <dt class="text-xs text-slate-500 font-medium uppercase tracking-wide">{{ t('common.status') }}</dt>
                    <dd class="mt-1">
                        {% if currentCompany.status == 'active' %}
                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-green-100 text-green-800">
                            {{ t('dashboard.active') }}
                        </span>
                        {% else %}
                        <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-red-100 text-red-800">
                            {{ t('company.status.suspended') }}
                        </span>
                        {% endif %}
                    </dd>
                </div>
            </dl>
        </div>
    </div>
</main>
{% endblock %}
