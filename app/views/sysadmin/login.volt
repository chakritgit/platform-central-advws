{% extends 'layouts/loginwrap.volt' %}

{% block content %}
<div class="grid grid-cols-1 min-h-100 justify-center -mt-3 pb-16 items-center gradient-background flex-1">
    <div class="w-full max-w-md mx-auto grid grid-cols-1 mt-12 gap-8">
        <div class="sm:mx-auto sm:w-full sm:max-w-md">
            <h2 class="mt-6 text-center text-3xl font-extrabold text-gray-900 notosan">
                <i class="fas fa-shield-halved text-purple-600 mr-2"></i>
                {{ t('sysadmin.auth.sign_in') }}
            </h2>
            <p class="mt-2 text-center text-sm text-slate-500 notosan">{{ t('sysadmin.auth.subtitle') }}</p>
        </div>
        <div class="bg-white p-6 mx-5 md:mx-0 rounded-lg shadow-xl">
            <!-- Language switcher -->
            <div class="flex justify-end mb-4">
                <form id="loginLangForm" action="/sysadmin/set-language" method="POST" class="flex items-center gap-2">
                    <input type="hidden" name="language_code" id="loginLangCode" value="{{ activeLanguage|default('th') }}">
                    <div class="relative group">
                        <div class="flex items-center gap-1.5 cursor-pointer text-sm text-slate-600 hover:text-slate-900">
                            <i class="fas fa-globe text-slate-400"></i>
                            <span class="notosan">
                                {% if activeLanguage == 'en' %}
                                    {{ t('layout.language.english') }}
                                {% else %}
                                    {{ t('layout.language.thai_default') }}
                                {% endif %}
                            </span>
                        </div>
                        <div class="absolute right-0 w-36 bg-white rounded-md shadow-lg py-1 z-20 border border-slate-100 hidden group-hover:block">
                            <a href="javascript:void(0)" onclick="document.getElementById('loginLangCode').value='th';document.getElementById('loginLangForm').submit()"
                                class="block px-3 py-1.5 text-sm text-slate-700 hover:bg-slate-100 notosan {{ activeLanguage == 'th' or activeLanguage is not defined ? 'font-semibold text-blue-600' : '' }}">
                                {{ t('layout.language.thai_default') }}
                            </a>
                            <a href="javascript:void(0)" onclick="document.getElementById('loginLangCode').value='en';document.getElementById('loginLangForm').submit()"
                                class="block px-3 py-1.5 text-sm text-slate-700 hover:bg-slate-100 notosan {{ activeLanguage == 'en' ? 'font-semibold text-blue-600' : '' }}">
                                {{ t('layout.language.english') }}
                            </a>
                        </div>
                    </div>
                </form>
            </div>

            <form action="/sysadmin/login/authenticate" method="POST" class="flex flex-col gap-y-4">

                <!-- Email Input -->
                <div>
                    <label for="email" class="block text-md font-medium text-gray-700 notosan">{{ t('auth.email') }}</label>
                    <input type="email" name="email" id="email" required tabindex="1" autocomplete="email"
                        class="mt-1 block text-black w-full px-3 py-2 border border-gray-300 rounded-md shadow-sm focus:outline-none focus:ring-purple-500 focus:border-purple-500">
                    <p class="mt-1 text-xs text-slate-400 notosan">{{ t('sysadmin.auth.email_hint') }}</p>
                </div>

                <!-- Password Input -->
                <div>
                    <label for="password" class="block text-md font-medium text-gray-700 notosan">{{ t('auth.password') }}</label>
                    <input type="password" name="password" id="password" required tabindex="2"
                        class="mt-1 block text-black w-full px-3 py-2 border border-gray-300 rounded-md shadow-sm focus:outline-none focus:ring-purple-500 focus:border-purple-500">
                </div>

                <!-- Submit Button -->
                <div>
                    <button type="submit" tabindex="3"
                        class="w-full notosan cursor-pointer flex justify-center py-2 px-4 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-purple-600 hover:bg-purple-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-purple-500">
                        <i class="fas fa-shield-halved mr-2"></i>
                        {{ t('sysadmin.auth.sign_in') }}
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>
{% endblock %}
