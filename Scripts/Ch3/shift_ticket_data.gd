# shift_ticket_data.gd — Easy / Medium / Hard Django-only Shift tasks & recurring floor incidents
extends RefCounted
class_name ShiftTicketData

const GetHubTicketScript := preload("res://Scripts/Interactables/gethub_ticket.gd")

const DIFFICULTY_CONFIG := {
	"easy": {"label": "EASY", "quota": 4, "ticket_count": 2, "base_per_task": 25, "clear_bonus": 20},
	"medium": {"label": "MED", "quota": 5, "ticket_count": 3, "base_per_task": 45, "clear_bonus": 50},
	"hard": {"label": "HARD", "quota": 6, "ticket_count": 3, "base_per_task": 65, "clear_bonus": 90}
}

const EASY_TICKETS := [
	{
		"id": "easy_filter_active",
		"title": "Filter Active Students",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Student",
			"",
			"def get_active_students():",
			"    # TODO: Return students where is_active=True",
			"    return "
		],
		"mission_steps": [
			"**Inspect the starter view:** Review the **Student** import and locate **get_active_students()**.",
			"**Choose the active records:** Build a queryset that limits the result to active students.",
			"**Return the queryset:** Return the filtered queryset from the view function.",
			"**Run the check:** Run the local ticket check after completing the view."
		],
		"expected_answers": [
			"Student.objects.filter(is_active=True)",
			"Student.objects.filter(is_active=True).all()"
		],
		"validation_mode": "server_ast",
		"solution_code": "from .models import Student\n\ndef get_active_students():\n    return Student.objects.filter(is_active=True)",
		"correct_output": "200 OK — Returned active students only.",
		"error_output": "views.py: Check the active-student filter and return statement inside get_active_students().",
		"hints": ["Inspect the model manager and the boolean field mentioned in the ticket."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the starter view","description":"Review the [b]Student[/b] import and locate [b]get_active_students()[/b].","trigger":"file_opened","validator_value":"views.py","hints":["Start with the supplied model import.","Find the function that will return the student records.","The function is get_active_students(); keep the result inside its body."]},
			{"id":"filter","title":"Choose the active records","description":"Build a queryset that limits the result to active students.","trigger":"code_contains","validator_value":"filter","validator_file":"views.py","hints":["Use the model manager to build a queryset.","The ticket refers to the is_active field.","Pass the active field condition to the queryset filtering method."]},
			{"id":"return","title":"Return the queryset","description":"Return the filtered queryset from the view function.","trigger":"code_contains","validator_value":"return","validator_file":"views.py","hints":["The function needs to give its query result back to its caller.","Keep the return statement inside get_active_students().","Return the queryset you built, optionally ending with .all()."]},
			{"id":"verify","title":"Run the check","description":"Run the local ticket check after completing the view.","trigger":"run_executed","validator_value":"success","hints":["Check the function after editing it.","The check looks for a queryset and its active-only condition.","A passing result confirms the function returns active students only."]}
		],
		"source": "Django 6.1 Docs (QuerySets) | https://docs.djangoproject.com/en/6.1/topics/db/queries/"
	},
	{
		"id": "easy_url_path",
		"title": "Register Portal Home URL",
		"topic": "python",
		"type": "free_type",
		"file_name": "urls.py",
		"code_lines": [
			"from django.urls import path",
			"from . import views",
			"",
			"urlpatterns = [",
			"    # TODO: Map 'dashboard/' to views.dashboard with name='dashboard'",
			"    ",
			"]"
		],
		"mission_steps": [
			"**Inspect the URL configuration:** Review the imports and locate the urlpatterns list.",
			"**Connect the dashboard route:** Add the **`dashboard/`** route and connect it to the dashboard view.",
			"**Name the route:** Give the URL pattern the stable name **`dashboard`**.",
			"**Run the check:** Run the local URL configuration check."
		],
		"expected_answers": [
			"path('dashboard/', views.dashboard, name='dashboard'),",
			"path(\"dashboard/\", views.dashboard, name=\"dashboard\"),",
			"path('dashboard/', views.dashboard, name='dashboard')"
		],
		"correct_output": "URLCheck OK — /dashboard/ resolves to views.dashboard.",
		"error_output": "urls.py: Check the dashboard path, its views.dashboard target, and its route name inside urlpatterns.",
		"validation_mode": "server_ast",
		"solution_code": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    path('dashboard/', views.dashboard, name='dashboard'),\n]",
		"hints": ["Trace how path() connects a URL pattern to a view."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the URL configuration","description":"Review the imports and locate the urlpatterns list.","trigger":"file_opened","validator_value":"urls.py","hints":["Find the URL helper imported at the top of the file.","Look for the list that Django reads for routes.","The route belongs inside urlpatterns and uses the imported path helper."]},
			{"id":"path","title":"Connect the dashboard route","description":"Add the [b]dashboard/[/b] route and connect it to the dashboard view.","trigger":"code_contains","validator_value":"dashboard","validator_file":"urls.py","hints":["The URL should end with a slash.","Use the dashboard view already imported from the local views module.","Pass the URL string and views.dashboard to path()."]},
			{"id":"name","title":"Name the route","description":"Give the URL pattern the stable name [b]dashboard[/b].","trigger":"code_contains","validator_value":"name","validator_file":"urls.py","hints":["Named routes can be reversed elsewhere in Django.","The route's name should match its purpose.","Set the name keyword argument to dashboard."]},
			{"id":"verify","title":"Run the check","description":"Run the local URL configuration check.","trigger":"run_executed","validator_value":"success","hints":["Review the route's position in the URL list.","The check verifies path, view target, and name together.","A passing result confirms dashboard/ resolves to the dashboard view."]}
		],
		"source": "Django 6.1 Docs (URL dispatcher) | https://docs.djangoproject.com/en/6.1/topics/http/urls/"
	},
	{
		"id": "easy_render_template",
		"title": "Render Dashboard Template",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from django.shortcuts import render",
			"",
			"def dashboard(request):",
			"    context = {'title': 'DJQ Portal'}",
			"    # TODO: Render 'portal/dashboard.html' with context",
			"    return "
		],
		"mission_steps": [
			"**Inspect the view context:** Review the render import and context already prepared by **dashboard()**.",
			"**Render the dashboard template:** Return a rendered response from the dashboard view.",
			"**Run the check:** Run the local view check after completing the response."
		],
		"expected_answers": [
			"render(request, 'portal/dashboard.html', context)",
			"render(request, \"portal/dashboard.html\", context)"
		],
		"correct_output": "200 OK — Rendered portal/dashboard.html.",
		"error_output": "views.py: Check the render import and return call inside dashboard(request).",
		"validation_mode": "server_ast",
		"solution_code": "from django.shortcuts import render\n\ndef dashboard(request):\n    context = {'title': 'DJQ Portal'}\n    return render(request, 'portal/dashboard.html', context)",
		"hints": ["The view already has a context dictionary prepared for the template."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the view context","description":"Review the render import and context already prepared by dashboard().","trigger":"file_opened","validator_value":"views.py","hints":["Check which shortcut is imported from django.shortcuts.","Read the context assignment before adding the response.","Use the existing context variable rather than rebuilding it."]},
			{"id":"render","title":"Render the dashboard template","description":"Return a rendered response from the dashboard view.","trigger":"code_contains","validator_value":"render","validator_file":"views.py","hints":["The template path is shown in the ticket requirements.","Pass the request, template path, and existing context to Django's shortcut.","The render call belongs in a return statement inside dashboard()."]},
			{"id":"verify","title":"Run the check","description":"Run the local view check after completing the response.","trigger":"run_executed","validator_value":"success","hints":["Check that the render call uses the provided context.","The local check verifies the template path and return structure.","A passing result confirms the dashboard template is rendered with its context."]}
		],
		"source": "Django 6.1 Docs (Shortcuts) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#render"
	},
	{
		"id": "easy_model_str",
		"title": "Fix Course __str__ Display",
		"topic": "python",
		"type": "free_type",
		"file_name": "models.py",
		"code_lines": [
			"from django.db import models",
			"",
			"class Course(models.Model):",
			"    code = models.CharField(max_length=20)",
			"    def __str__(self):",
			"        # TODO: Return self.code",
			"        return "
		],
		"mission_steps": [
			"**Inspect the Course model:** Review the model field and locate its string representation method.",
			"**Return a readable course label:** Make the string representation use the identifying course field.",
			"**Run the check:** Run the local model check after completing __str__()."
		],
		"expected_answers": ["self.code"],
		"correct_output": "Admin display updated — shows course code cleanly.",
		"error_output": "models.py: Check that Course.__str__() returns the code field from inside the method.",
		"validation_mode": "server_ast",
		"solution_code": "from django.db import models\n\nclass Course(models.Model):\n    code = models.CharField(max_length=20)\n\n    def __str__(self):\n        return self.code",
		"hints": ["The Course model already stores a short code for display."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the Course model","description":"Review the model field and locate its string representation method.","trigger":"file_opened","validator_value":"models.py","hints":["Find the field that identifies each course.","Django calls a special method when it needs a readable object label.","Locate __str__() inside the Course model."]},
			{"id":"method","title":"Return a readable course label","description":"Make the string representation use the identifying course field.","trigger":"code_contains","validator_value":"def\\s+__str__","validator_file":"models.py","hints":["The display method should return a value, not print it.","Use the existing course field rather than a new label.","Return the instance's code attribute from __str__()."]},
			{"id":"verify","title":"Run the check","description":"Run the local model check after completing __str__().","trigger":"run_executed","validator_value":"success","hints":["Review the return statement's nesting inside the method.","The check looks for the Course model and its string method.","A passing result confirms the course code is used as its display label."]}
		],
		"source": "Django 6.1 Docs (Models) | https://docs.djangoproject.com/en/6.1/ref/models/instances/#str"
	},
	{
		"id": "easy_get_object_404",
		"title": "Return 404 for Missing Student",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from django.shortcuts import get_object_or_404",
			"from .models import Student",
			"",
			"def student_detail(request, pk):",
			"    # TODO: Fetch Student by pk or raise 404",
			"    student = "
		],
		"mission_steps": [
			"**Inspect the detail view:** Review the lookup helper import and locate **student_detail()**.",
			"**Look up the requested student:** Use Django's missing-object-aware lookup for the **Student** model and URL key.",
			"**Run the check:** Run the local lookup check and review its simulated missing-record result."
		],
		"expected_answers": ["get_object_or_404(Student, pk=pk)"],
		"correct_output": "404 handled cleanly for missing primary keys.",
		"error_output": "views.py: Check the lookup helper, Student model, and pk argument inside student_detail().",
		"validation_mode": "server_ast",
		"solution_code": "from django.shortcuts import get_object_or_404\nfrom .models import Student\n\ndef student_detail(request, pk):\n    student = get_object_or_404(Student, pk=pk)",
		"hints": ["Use the supplied shortcut for lookups that should return a 404 when missing."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the detail view","description":"Review the lookup helper import and locate student_detail().","trigger":"file_opened","validator_value":"views.py","hints":["Check the shortcut imported from django.shortcuts.","The URL primary key is available as pk.","The function is student_detail(request, pk); place the lookup in its body."]},
			{"id":"lookup","title":"Look up the requested student","description":"Use Django's missing-object-aware lookup for the [b]Student[/b] model and URL key.","trigger":"code_contains","validator_value":"get_object_or_404","validator_file":"views.py","hints":["A direct get() can raise DoesNotExist when the key is unknown.","Use the helper imported at the top of the file.","Pass Student and pk=pk to the lookup helper, then assign the result to student."]},
			{"id":"verify","title":"Run the check","description":"Run the local lookup check and review its simulated missing-record result.","trigger":"run_executed","validator_value":"success","hints":["Check that the helper receives the URL's primary key.","The local check represents a missing record as a 404 response.","A passing result confirms the lookup uses Django's 404-aware helper."]}
		],
		"source": "Django 6.1 Docs (get_object_or_404) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#get-object-or-404"
	}
]

const MEDIUM_TICKETS := [
	{
		"id": "shift_nplus1",
		"title": "Fix N+1 Classroom Query",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Student",
			"",
			"def get_students_with_classrooms():",
			"    # TODO: Use select_related('profile__classroom') to avoid N+1 queries",
			"    return "
		],
		"mission_steps": [
			"**Inspect the classroom query:** In [b]views.py[/b], locate [b]get_students_with_classrooms()[/b] and review how it queries [b]Student[/b] records.",
			"**Load related records efficiently:** The roster repeatedly needs each student's [b]profile[/b] and [b]classroom[/b]. Update the queryset so that related data is loaded efficiently with the student records.",
			"**Return the query result:** Return the optimized queryset from the named function.",
			"**Run the local check:** Run the ticket check after completing the query."
		],
		"expected_answers": [
			"Student.objects.select_related('profile__classroom').all()",
			"Student.objects.select_related(\"profile__classroom\").all()",
			"Student.objects.select_related('profile__classroom')",
			"Student.objects.select_related(\"profile__classroom\")"
		],
		"correct_output": "200 OK — Query count dropped from 201 queries to 1 SQL JOIN!",
		"error_output": "views.py: Keep the Student import, use select_related() with the profile-to-classroom relationship path, and return that queryset inside get_students_with_classrooms().",
		"validation_mode": "server_ast",
		"solution_code": "from .models import Student\n\ndef get_students_with_classrooms():\n    return Student.objects.select_related('profile__classroom').all()",
		"hints": ["The roster currently repeats a lookup while reading each student's classroom information.", "Check whether the relationship is single-valued or collection-valued before choosing an eager-loading strategy.", "Update the queryset in get_students_with_classrooms() so the related classroom data is fetched efficiently."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the classroom query","description":"In [b]views.py[/b], locate [b]get_students_with_classrooms()[/b] and review how it queries [b]Student[/b] records.","trigger":"file_opened","validator_value":"views.py","hints":["Open the file named in the ticket.","Find the function responsible for classroom results.","The supplied function is get_students_with_classrooms(); keep its query in that body."]},
			{"id":"join","title":"Load related records efficiently","description":"The roster repeatedly needs each student's [b]profile[/b] and [b]classroom[/b]. Update the queryset so that related data is loaded efficiently with the student records.","trigger":"code_contains","validator_value":"select_related","validator_file":"views.py","hints":["The N+1 issue comes from loading related objects repeatedly.","This relationship uses a database join rather than a separate query per row.","Use select_related() on Student.objects and provide the profile-to-classroom relationship path."]},
			{"id":"return","title":"Return the query result","description":"Return the optimized queryset from the named function.","trigger":"code_contains","validator_value":"return","validator_file":"views.py","hints":["A queryset needs to be returned to the caller.","Keep the return indented inside get_students_with_classrooms().","Return the Student queryset after applying the related-object loading method."]},
			{"id":"verify","title":"Run the local check","description":"Run the ticket check after completing the query.","trigger":"run_executed","validator_value":"success","hints":["Review the function and its queryset before running.","The local check examines the relationship-loading method and placement.","A pass confirms the simulated requirement; it does not execute Django or measure real query counts."]}
		],
		"source": "Django 6.1 Docs (select_related) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#select-related"
	},
	{
		"id": "shift_pagination",
		"title": "Enable DRF PageNumberPagination",
		"topic": "python",
		"type": "free_type",
		"file_name": "settings.py",
		"code_lines": [
			"REST_FRAMEWORK = {",
			"    # TODO: Set DEFAULT_PAGINATION_CLASS to PageNumberPagination",
			"    ",
			"    'PAGE_SIZE': 20",
			"}"
		],
		"mission_steps": [
			"**Inspect REST framework settings:** Open [b]settings.py[/b] and locate [b]REST_FRAMEWORK[/b].",
			"**Add the pagination setting:** Add the pagination configuration inside [b]REST_FRAMEWORK[/b].",
			"**Choose page-number pagination:** Configure page-based pagination inside [b]REST_FRAMEWORK[/b] while preserving the supplied page size.",
			"**Run the local check:** Run the check and confirm the existing [b]PAGE_SIZE = 20[/b] is preserved."
		],
		"expected_answers": [
			"'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination',",
			"\"DEFAULT_PAGINATION_CLASS\": \"rest_framework.pagination.PageNumberPagination\",",
			"'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination'"
		],
		"correct_output": "Pagination active — API now returns 20 records per page.",
		"error_output": "settings.py: Add DEFAULT_PAGINATION_CLASS inside the REST_FRAMEWORK dictionary and point it to DRF's PageNumberPagination class. Preserve PAGE_SIZE = 20.",
		"validation_mode": "server_ast",
		"solution_code": "REST_FRAMEWORK = {\n    'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination',\n    'PAGE_SIZE': 20,\n}",
		"hints": ["The API response should be divided into pages instead of returning the full collection at once.", "Configure the pagination behavior through the existing REST_FRAMEWORK settings.", "Keep the page size already supplied by the challenge."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect REST framework settings","description":"Open [b]settings.py[/b] and locate [b]REST_FRAMEWORK[/b].","trigger":"file_opened","validator_value":"settings.py","hints":["Open the file named in the ticket.","Find the dictionary configuring Django REST framework.","The starter already provides REST_FRAMEWORK and PAGE_SIZE; add the missing configuration there."]},
			{"id":"key","title":"Add the pagination setting","description":"Add the pagination configuration inside [b]REST_FRAMEWORK[/b].","trigger":"code_contains","validator_value":"DEFAULT_PAGINATION_CLASS","validator_file":"settings.py","hints":["The missing value belongs inside the REST_FRAMEWORK braces.","The key identifies which default pagination class DRF should use.","Add DEFAULT_PAGINATION_CLASS as a string key in that dictionary."]},
			{"id":"class_path","title":"Choose page-number pagination","description":"Configure page-based pagination inside [b]REST_FRAMEWORK[/b] while preserving the supplied page size.","trigger":"code_contains","validator_value":"PageNumberPagination","validator_file":"settings.py","hints":["The setting's value is a dotted class path, represented as a string.","It belongs to the rest_framework.pagination module.","Use the PageNumberPagination class from rest_framework.pagination."]},
			{"id":"verify","title":"Run the local check","description":"Run the check and confirm the existing [b]PAGE_SIZE = 20[/b] is preserved.","trigger":"run_executed","validator_value":"success","hints":["Check that both settings remain in REST_FRAMEWORK.","The pagination value must be a class path string and the page size stays 20.","A pass validates the simulated configuration structure, not a live DRF server."]}
		],
		"source": "Django REST Framework Docs (Pagination) | https://www.django-rest-framework.org/api-guide/pagination/"
	},
	{
		"id": "shift_permission",
		"title": "Lock Endpoint to Authenticated Users",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from rest_framework.viewsets import ModelViewSet",
			"from rest_framework.permissions import IsAuthenticated",
			"from .models import Report",
			"",
			"class ReportViewSet(ModelViewSet):",
			"    queryset = Report.objects.all()",
			"    # TODO: Require authenticated users only",
			"    "
		],
		"mission_steps": [
			"**Inspect the report viewset:** Review the DRF imports and locate [b]ReportViewSet[/b].",
			"**Choose an access policy:** The report endpoint should reject requests from users who have not authenticated.",
			"**Place the policy on the viewset:** Apply the supplied authentication policy to [b]ReportViewSet[/b].",
			"**Run the local check:** Run the access-control check."
		],
		"expected_answers": [
			"permission_classes = [IsAuthenticated]",
			"permission_classes=[IsAuthenticated]"
		],
		"correct_output": "401 Unauthorized returned to anonymous callers; authenticated staff allowed.",
		"error_output": "views.py: Keep the DRF imports and ReportViewSet structure, then set permission_classes to include IsAuthenticated inside the class body.",
		"validation_mode": "server_ast",
		"solution_code": "from rest_framework.viewsets import ModelViewSet\nfrom rest_framework.permissions import IsAuthenticated\nfrom .models import Report\n\nclass ReportViewSet(ModelViewSet):\n    queryset = Report.objects.all()\n    permission_classes = [IsAuthenticated]",
		"hints": ["The endpoint should be unavailable to anonymous clients.", "Use the authentication-related permission class already imported by the starter.", "Configure the view's permission setting so a signed-in user is required."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the report viewset","description":"Review the DRF imports and locate [b]ReportViewSet[/b].","trigger":"file_opened","validator_value":"views.py","hints":["Open the file named in the ticket.","Find the class that exposes report endpoints.","The starter provides the imports and ReportViewSet; retain them while adding the policy."]},
			{"id":"policy","title":"Choose an access policy","description":"The report endpoint should reject requests from users who have not authenticated.","trigger":"code_contains","validator_value":"IsAuthenticated","validator_file":"views.py","hints":["The endpoint must reject anonymous callers.","A DRF permission class has already been imported for this rule.","Use IsAuthenticated in the viewset's permission_classes list."]},
			{"id":"placement","title":"Place the policy on the viewset","description":"Apply the supplied authentication policy to [b]ReportViewSet[/b].","trigger":"code_contains","validator_value":"permission_classes","validator_file":"views.py","hints":["This is a class-level viewset setting.","Indent it at the same level as queryset.","Define permission_classes = [IsAuthenticated] inside ReportViewSet."]},
			{"id":"verify","title":"Run the local check","description":"Run the access-control check.","trigger":"run_executed","validator_value":"success","hints":["Review the class and its permission list before running.","The check confirms the policy is attached to this viewset.","A pass represents the simulated requirement; it does not send HTTP requests."]}
		],
		"source": "Django REST Framework Docs (Permissions) | https://www.django-rest-framework.org/api-guide/permissions/"
	},
	{
		"id": "shift_env_secret",
		"title": "Move SECRET_KEY to Environment",
		"topic": "python",
		"type": "free_type",
		"file_name": "settings.py",
		"code_lines": [
			"import os",
			"",
			"# TODO: Read DJANGO_SECRET_KEY from os.environ.get()",
			"SECRET_KEY = "
		],
		"mission_steps": [
			"**Inspect the secret setting:** Open [b]settings.py[/b] and review the import and assignment.",
			"**Read from the environment:** Read the secret from the process environment rather than keeping a hard-coded value in settings.",
			"**Name the environment variable:** Use the deployment variable [b]DJANGO_SECRET_KEY[/b] as the source for [b]SECRET_KEY[/b].",
			"**Run the local check:** Run the security configuration check."
		],
		"expected_answers": [
			"os.environ.get('DJANGO_SECRET_KEY')",
			"os.environ.get(\"DJANGO_SECRET_KEY\")"
		],
		"correct_output": "Security check passed — SECRET_KEY loaded safely from environment.",
		"error_output": "settings.py: Keep the os import and assign SECRET_KEY from os.environ.get() using the DJANGO_SECRET_KEY variable name.",
		"validation_mode": "server_ast",
		"solution_code": "import os\n\nSECRET_KEY = os.environ.get('DJANGO_SECRET_KEY')",
		"hints": ["A production secret should not be stored directly in the settings source.", "The deployment environment supplies the configured value to the running process.", "Read that value into Django's SECRET_KEY setting using the provided environment access setup."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the secret setting","description":"Open [b]settings.py[/b] and review the import and assignment.","trigger":"file_opened","validator_value":"settings.py","hints":["Open the file named in the ticket.","Find the SECRET_KEY assignment and keep the os import.","The assignment is already scaffolded; complete its value rather than adding a second setting."]},
			{"id":"environment","title":"Read from the environment","description":"Read the secret from the process environment rather than keeping a hard-coded value in settings.","trigger":"code_contains","validator_value":"os.environ.get","validator_file":"settings.py","hints":["The secret must come from outside the committed source file.","Python exposes process environment values through os.environ.","Call os.environ.get() to retrieve the configured secret."]},
			{"id":"variable","title":"Name the environment variable","description":"Use the deployment variable [b]DJANGO_SECRET_KEY[/b] as the source for [b]SECRET_KEY[/b].","trigger":"code_contains","validator_value":"DJANGO_SECRET_KEY","validator_file":"settings.py","hints":["The environment lookup takes the variable name as a string.","Use the Django-specific secret variable named in the ticket.","Pass 'DJANGO_SECRET_KEY' to the environment lookup."]},
			{"id":"verify","title":"Run the local check","description":"Run the security configuration check.","trigger":"run_executed","validator_value":"success","hints":["Review the assignment and keep the os import intact.","The check looks for an environment lookup rather than a hardcoded secret.","A pass validates the simulated setting; it does not load an actual deployment environment."]}
		],
		"source": "Django 6.1 Docs (Deployment Checklist) | https://docs.djangoproject.com/en/6.1/howto/deployment/checklist/"
	},
	{
		"id": "shift_active_filter",
		"title": "Filter Active Enrollments (Newest First)",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Enrollment",
			"",
			"def get_active_enrollments():",
			"    # TODO: Filter is_active=True and order by '-created_at'",
			"    return "
		],
		"mission_steps": [
			"**Inspect the enrollment query:** Review the model import and locate the target function.",
			"**Keep active enrollments:** Filter the queryset using the Boolean activity field.",
			"**Sort newest first:** Order the filtered queryset by creation time descending.",
			"**Run the local check:** Run the queryset check after returning the chain."
		],
		"expected_answers": [
			"Enrollment.objects.filter(is_active=True).order_by('-created_at')",
			"Enrollment.objects.filter(is_active=True).order_by(\"-created_at\")"
		],
		"correct_output": "200 OK — Active enrollments returned in descending chronological order.",
		"error_output": "views.py: In get_active_enrollments(), filter Enrollment by the Boolean is_active field, then order by created_at descending and return the queryset.",
		"validation_mode": "server_ast",
		"solution_code": "from .models import Enrollment\n\ndef get_active_enrollments():\n    return Enrollment.objects.filter(is_active=True).order_by('-created_at')",
		"hints": ["The search term should match either the student's first name or email address.", "A match in either field should include the student, and capitalization should not matter.", "Combine the two case-insensitive conditions in the existing search function."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the enrollment query","description":"Review the model import and locate the target function.","trigger":"file_opened","validator_value":"views.py","hints":["Open the file named in the ticket.","Find the function that returns enrollment records.","The supplied function is get_active_enrollments(); keep the queryset inside its body."]},
			{"id":"filter","title":"Keep active enrollments","description":"Filter the queryset using the Boolean activity field.","trigger":"code_contains","validator_value":"filter","validator_file":"views.py","hints":["The task asks for only currently active records.","Use the queryset filtering method on Enrollment.objects.","Filter with the keyword condition is_active=True."]},
			{"id":"order","title":"Sort newest first","description":"Order the filtered queryset by creation time descending.","trigger":"code_contains","validator_value":"order_by","validator_file":"views.py","hints":["The ticket specifies newest records first.","Django expresses descending order with a leading minus on the field name.","Call order_by('-created_at') after the active filter."]},
			{"id":"verify","title":"Run the local check","description":"Run the queryset check after returning the chain.","trigger":"run_executed","validator_value":"success","hints":["Check that both filtering and ordering occur in the function.","The final queryset should be returned to the caller.","A pass confirms the simulated query structure; it does not query a database."]}
		],
		"source": "Django 6.1 Docs (QuerySets) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/"
	}
]

const HARD_TICKETS := [
	{
		"id": "hard_prefetch_related",
		"title": "Optimize Many-to-Many Tags Query",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Ticket",
			"",
			"def list_tickets_with_tags():",
			"    # TODO: Prefetch 'tags' and select_related 'assignee' on Ticket.objects",
			"    return "
		],
		"mission_steps": [
			"**Inspect the ticket query:** Review the Ticket import and locate [b]list_tickets_with_tags()[/b].",
			"**Load the assignee relation:** Avoid a separate lookup for each ticket's [b]assignee[/b] by loading that single-valued relationship efficiently with the ticket queryset.",
			"**Load tags efficiently:** Load the many-to-many tags in a batch so reading tags does not trigger a separate lookup for each ticket.",
			"**Run the local check:** Run the check after both relationship-loading methods are in place."
		],
		"expected_answers": [
			"Ticket.objects.select_related('assignee').prefetch_related('tags').all()",
			"Ticket.objects.select_related('assignee').prefetch_related('tags')",
			"Ticket.objects.prefetch_related('tags').select_related('assignee').all()",
			"Ticket.objects.prefetch_related('tags').select_related('assignee')"
		],
		"correct_output": "200 OK — 150 queries reduced to 2!",
		"error_output": "views.py: In list_tickets_with_tags(), return Ticket.objects with select_related('assignee') and prefetch_related('tags').",
		"validation_mode": "server_ast",
		"solution_code": "from .models import Ticket\n\ndef list_tickets_with_tags():\n    return Ticket.objects.select_related('assignee').prefetch_related('tags').all()",
		"hints": ["The page reads a collection of related records for each item in the main result.", "A collection-valued relationship needs batched loading rather than one query per parent.", "Optimize the existing queryset so the main objects and related collection are fetched efficiently."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the ticket query","description":"Review the Ticket import and locate [b]list_tickets_with_tags()[/b].","trigger":"file_opened","validator_value":"views.py","hints":["Open the file named in the ticket.","Find the function that builds the ticket list.","Keep the queryset in list_tickets_with_tags() and preserve the supplied model import."]},
			{"id":"join","title":"Load the assignee relation","description":"Avoid a separate lookup for each ticket's [b]assignee[/b] by loading that single-valued relationship efficiently with the ticket queryset.","trigger":"code_contains","validator_value":"select_related","validator_file":"views.py","hints":["The assignee relation points to one related record.","Django can fetch this kind of relation with a SQL join.","Use select_related('assignee') on Ticket.objects."]},
			{"id":"prefetch","title":"Load tags efficiently","description":"Load the many-to-many tags in a batch so reading tags does not trigger a separate lookup for each ticket.","trigger":"code_contains","validator_value":"prefetch_related","validator_file":"views.py","hints":["Tags are a collection, so a join alone is not the appropriate optimization.","Django batches collection relations with its prefetch method.","Add prefetch_related('tags') to the Ticket queryset and return the chain."]},
			{"id":"verify","title":"Run the local check","description":"Run the check after both relationship-loading methods are in place.","trigger":"run_executed","validator_value":"success","hints":["Review the query inside the named function.","Both relation-loading methods must apply to the same queryset.","A pass confirms the simulated query structure; it does not measure real database queries."]}
		],
		"source": "Django 6.1 Docs (prefetch_related) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#prefetch-related"
	},
	{
		"id": "hard_q_lookup",
		"title": "Build OR Search with Q Objects",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from django.db.models import Q",
			"from .models import Student",
			"",
			"def search_students(term):",
			"    # TODO: Filter where first_name__icontains=term OR email__icontains=term",
			"    return "
		],
		"mission_steps": [
			"**Inspect the student search:** Review the Q import and locate [b]search_students(term)[/b].",
			"**Search the first field:** Include students whose [b]first_name[/b] contains the search term, ignoring capitalization.",
			"**Combine both search fields:** Also search [b]email[/b] the same way; include a student when either field matches.",
			"**Run the local check:** Run the check after applying the combined Q condition to [b]Student[/b]."
		],
		"expected_answers": [
			"Student.objects.filter(Q(first_name__icontains=term) | Q(email__icontains=term))",
			"Student.objects.filter(Q(first_name__icontains=term)|Q(email__icontains=term))"
		],
		"correct_output": "200 OK — Search matches either first_name or email.",
		"error_output": "views.py: In search_students(term), filter Student with two Q conditions joined by |: first_name__icontains=term and email__icontains=term.",
		"validation_mode": "server_ast",
		"solution_code": "from django.db.models import Q\nfrom .models import Student\n\ndef search_students(term):\n    return Student.objects.filter(Q(first_name__icontains=term) | Q(email__icontains=term))",
		"hints": ["The search should check both first name and email for the supplied term.", "The match must ignore capitalization and either field can qualify a student.", "Combine the two conditions so the queryset includes records matching either field."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the student search","description":"Review the Q import and locate [b]search_students(term)[/b].","trigger":"file_opened","validator_value":"views.py","hints":["Open the file named in the ticket.","Find the function that accepts a search term.","The Q helper and Student model imports are supplied; keep both available."]},
			{"id":"first_lookup","title":"Search the first field","description":"Include students whose [b]first_name[/b] contains the search term, ignoring capitalization.","trigger":"code_contains","validator_value":"first_name__icontains","validator_file":"views.py","hints":["The first searchable field is a name field.","Django's lookup suffix can match a substring without case sensitivity.","Build Q(first_name__icontains=term)."]},
			{"id":"or_lookup","title":"Combine both search fields","description":"Also search [b]email[/b] the same way; include a student when either field matches.","trigger":"code_contains","validator_value":"|","validator_file":"views.py","hints":["A match in either field should include the student.","In Django Q expressions, the pipe operator represents OR.","Combine Q(first_name__icontains=term) with Q(email__icontains=term) using |."]},
			{"id":"verify","title":"Run the local check","description":"Run the check after applying the combined Q condition to [b]Student[/b].","trigger":"run_executed","validator_value":"success","hints":["Check that both conditions use the same term.","The two Q expressions belong inside Student.objects.filter().","A pass confirms the simulated OR query shape; it does not execute SQL."]}
		],
		"source": "Django 6.1 Docs (Q objects) | https://docs.djangoproject.com/en/6.1/topics/db/queries/#complex-lookups-with-q-objects"
	},
	{
		"id": "hard_atomic_tx",
		"title": "Wrap Credit Transfer in Atomic Transaction",
		"topic": "python",
		"type": "free_type",
		"file_name": "services.py",
		"code_lines": [
			"from django.db import transaction",
			"",
			"def transfer_credits(sender, receiver, amount):",
			"    # TODO: Protect both balance changes so they either both succeed or neither is committed.",
			"    with ",
			"        sender.credits -= amount",
			"        receiver.credits += amount"
		],
		"mission_steps": [
			"**Inspect the credit transfer:** Review the transaction import, function, and both balance updates.",
			"**Start an atomic transaction:** Keep the sender debit and receiver credit in one all-or-nothing database operation.",
			"**Protect both balance changes:** If either balance update fails, neither change should remain applied.",
			"**Run the local check:** Run the check after both writes are protected."
		],
		"expected_answers": [
			"transaction.atomic():",
			"with transaction.atomic():"
		],
		"correct_output": "ACID check passed — partial credit writes prevented.",
		"error_output": "services.py: Put `with transaction.atomic():` inside transfer_credits() and indent both balance updates within its block.",
		"validation_mode": "server_ast",
		"solution_code": "from django.db import transaction\n\ndef transfer_credits(sender, receiver, amount):\n    with transaction.atomic():\n        sender.credits -= amount\n        receiver.credits += amount",
		"hints": ["A failure between these balance writes could leave the records inconsistent.", "Group the debit and credit so they commit together or both roll back.", "Place the existing updates inside one protected database operation."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the credit transfer","description":"Review the transaction import, function, and both balance updates.","trigger":"file_opened","validator_value":"services.py","hints":["Open the file named in the ticket.","Find transfer_credits() and note where both balances change.","The starter includes transaction and both updates; the context manager is the missing safeguard."]},
			{"id":"atomic","title":"Start an atomic transaction","description":"Keep the sender debit and receiver credit in one all-or-nothing database operation.","trigger":"code_contains","validator_value":"transaction.atomic","validator_file":"services.py","hints":["The two writes should be treated as one unit.","Django's transaction module exposes an atomic context manager.","Add `with transaction.atomic():` in transfer_credits()."]},
			{"id":"scope","title":"Protect both balance changes","description":"If either balance update fails, neither change should remain applied.","trigger":"code_contains","validator_value":"receiver.credits","validator_file":"services.py","hints":["The context manager only protects statements in its indented body.","Both the debit and credit must share the same transaction scope.","Place sender.credits -= amount and receiver.credits += amount beneath the with statement at one indentation level."]},
			{"id":"verify","title":"Run the local check","description":"Run the check after both writes are protected.","trigger":"run_executed","validator_value":"success","hints":["Review indentation and confirm both updates are within the block.","The check verifies the transaction scope in the supplied function.","A pass confirms the simulated structure; it does not open a database transaction."]}
		],
		"source": "Django 6.1 Docs (Transactions) | https://docs.djangoproject.com/en/6.1/topics/db/transactions/"
	},
	{
		"id": "hard_serializer_validate",
		"title": "Reject Negative Grade in Serializer",
		"topic": "python",
		"type": "free_type",
		"file_name": "serializers.py",
		"code_lines": [
			"from rest_framework import serializers",
			"",
			"class GradeSerializer(serializers.ModelSerializer):",
			"    def validate_score(self, value):",
			"        if value < 0:",
			"            # TODO: Raise serializers.ValidationError('Score cannot be negative')",
			"            ",
			"        return value"
		],
		"mission_steps": [
			"**Inspect score validation:** Review GradeSerializer and its [b]validate_score(value)[/b] method.",
			"**Reject invalid scores:** Raise a DRF validation error within the negative-score branch.",
			"**Keep the valid path:** Preserve the method-level return for non-negative scores after the guard.",
			"**Run the local check:** Run the check after completing the invalid and valid paths."
		],
		"expected_answers": [
			"raise serializers.ValidationError('Score cannot be negative')",
			"raise serializers.ValidationError(\"Score cannot be negative\")"
		],
		"correct_output": "400 Bad Request returned cleanly on negative score.",
		"error_output": "serializers.py: Inside `if value < 0`, raise serializers.ValidationError with the negative-score message; keep `return value` after the guard.",
		"validation_mode": "server_ast",
		"solution_code": "from rest_framework import serializers\n\nclass GradeSerializer(serializers.ModelSerializer):\n    def validate_score(self, value):\n        if value < 0:\n            raise serializers.ValidationError('Score cannot be negative')\n        return value",
		"hints": ["The points field must reject values below zero while allowing valid values through.", "Use the serializer's field-specific validation hook for this rule.", "Signal invalid input with a clear DRF validation error and return the accepted value."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect score validation","description":"Review GradeSerializer and its [b]validate_score(value)[/b] method.","trigger":"file_opened","validator_value":"serializers.py","hints":["Open the file named in the ticket.","Find the field-level validation method and its negative-value guard.","The serializer, method, condition, and valid-value return are supplied; fill the rejection branch."]},
			{"id":"raise","title":"Reject invalid scores","description":"Raise a DRF validation error within the negative-score branch.","trigger":"code_contains","validator_value":"ValidationError","validator_file":"serializers.py","hints":["The client should receive a clear validation response for invalid input.","Use the exception provided by the imported serializers module.","Raise serializers.ValidationError with the message 'Score cannot be negative' inside the if block."]},
			{"id":"message","title":"Keep the valid path","description":"Preserve the method-level return for non-negative scores after the guard.","trigger":"code_contains","validator_value":"return value","validator_file":"serializers.py","hints":["Valid scores should pass through unchanged.","The return should run after the negative-only condition, not inside it.","Keep `return value` indented in validate_score() but outside the `if value < 0` block."]},
			{"id":"verify","title":"Run the local check","description":"Run the check after completing the invalid and valid paths.","trigger":"run_executed","validator_value":"success","hints":["Review the nesting of raise and return.","The error belongs under the negative guard; the normal return follows it.","A pass checks this simulated validator structure; it does not invoke DRF." ]}
		],
		"source": "DRF Docs (Serializer Validation) | https://www.django-rest-framework.org/api-guide/serializers/#field-level-validation"
	},
	{
		"id": "hard_custom_perm",
		"title": "Enforce Owner-Only Object Permission",
		"topic": "python",
		"type": "free_type",
		"file_name": "permissions.py",
		"code_lines": [
			"from rest_framework.permissions import BasePermission",
			"",
			"class IsOwner(BasePermission):",
			"    def has_object_permission(self, request, view, obj):",
			"        # TODO: Return True only when obj.owner == request.user",
			"        return "
		],
		"mission_steps": [
			"**Inspect the ownership permission:** Review the [b]BasePermission[/b] import and [b]has_object_permission()[/b] method.",
			"**Check who owns the object:** Allow access only when the object belongs to the user making the request.",
			"**Return the permission decision:** Return the correct allow-or-deny decision from [b]has_object_permission()[/b].",
			"**Run the local check:** Run the check after completing the owner comparison."
		],
		"expected_answers": [
			"obj.owner == request.user",
			"return obj.owner == request.user"
		],
		"correct_output": "403 Forbidden returned for non-owners.",
		"error_output": "permissions.py: In IsOwner.has_object_permission(), return whether obj.owner equals request.user. Keep the comparison inside the method.",
		"validation_mode": "server_ast",
		"solution_code": "from rest_framework.permissions import BasePermission\n\nclass IsOwner(BasePermission):\n    def has_object_permission(self, request, view, obj):\n        return obj.owner == request.user",
		"hints": ["Only the owner of the record should be allowed to proceed.", "Make the decision in the object-level permission method using the request and object.", "Return a Boolean ownership check so a different user is denied."],
		"interactive_steps": [
			{"id":"inspect","title":"Inspect the ownership permission","description":"Review the [b]BasePermission[/b] import and [b]has_object_permission()[/b] method.","trigger":"file_opened","validator_value":"permissions.py","hints":["Open the file named in the ticket.","Find the object-level permission method and its obj argument.","The IsOwner class and method signature are supplied; complete the ownership decision in its body."]},
			{"id":"compare","title":"Check who owns the object","description":"Allow access only when the object belongs to the user making the request.","trigger":"code_contains","validator_value":"obj.owner","validator_file":"permissions.py","hints":["The decision must depend on the requested object.","The request carries the current authenticated user.","Compare obj.owner with request.user using equality."]},
			{"id":"return","title":"Return the permission decision","description":"Return the correct allow-or-deny decision from [b]has_object_permission()[/b].","trigger":"code_contains","validator_value":"return","validator_file":"permissions.py","hints":["A permission method must return its allow-or-deny result.","Keep the expression in has_object_permission(), not at module level.","Return `obj.owner == request.user` from the method body."]},
			{"id":"verify","title":"Run the local check","description":"Run the check after completing the owner comparison.","trigger":"run_executed","validator_value":"success","hints":["Review that the comparison uses the request user and object owner.","The comparison should be the method's returned Boolean decision.","A pass confirms the simulated ownership rule; it does not send an HTTP request."]}
		],
		"source": "DRF Docs (Custom Permissions) | https://www.django-rest-framework.org/api-guide/permissions/#custom-permissions"
	}
]

const FIELD_INCIDENTS := [
	{
		"floor": 1,
		"floor_name": "Ground Floor",
		"target_node": "NPCMarioEllanCruz",
		"npc_name": "Mario Ellan Cruz",
		"mission_text": "Help Mario Ellan Cruz (Ground Floor)",
		"alert_text": "SLACK (Floor 1): Mario says the Client Kiosk is timing out!",
		"dialogue": [
			{"name": "Mario Ellan Cruz", "text": "Hey! The client demo kiosk on Ground Floor is freezing up whenever it loads student names!"},
			{"name": "Mario Ellan Cruz", "text": "Can you add select_related('student') to the kiosk query right now?"}
		],
		"challenge": {
			"id": "shift_field_f1_kiosk",
			"title": "HOTFIX: Fix Client Kiosk Timeout",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from .models import Enrollment",
				"",
				"def kiosk_roster():",
				"    # HOTFIX: Eager-load 'student' using select_related",
				"    return "
			],
			"mission_steps": ["**Locate the kiosk roster function:** Keep the query inside the existing [b]kiosk_roster()[/b] function.", "**Reduce relationship lookups:** Load the related student with the [b]Enrollment[/b] queryset.", "**Verify the completed queryset:** Return a queryset that includes the student relation."],
			"interactive_steps": [
			{"id": "kiosk_function", "title": "Locate the kiosk roster function", "description": "Keep the query inside the existing [b]kiosk_roster()[/b] function.", "trigger": "code_contains", "validator_value": "def\\s+kiosk_roster\\s*\\(", "validator_file": "views.py", "hints": ["The query belongs in the roster function.", "Find the function that builds the kiosk student list.", "Use the existing kiosk_roster() function; keep its query indented in the body."]},
			{"id": "kiosk_query", "title": "Reduce relationship lookups", "description": "Load the related student with the [b]Enrollment[/b] queryset.", "trigger": "code_contains", "validator_value": "Enrollment\\.objects", "validator_file": "views.py", "hints": ["The kiosk starts from Enrollment records.", "Look for Django's tool for joining a single-valued relationship.", "Apply select_related to the student relationship on Enrollment.objects."]},
			{"id": "kiosk_verify", "title": "Verify the completed queryset", "description": "Return a queryset that includes the student relation.", "trigger": "code_contains", "validator_value": "select_related", "validator_file": "views.py", "hints": ["Check that the related field name matches the model relationship.", "The queryset should be returned from kiosk_roster().", "Confirm the return uses select_related for student; an all() call is optional."]},
			],
			"hints": ["The roster query should start from enrollment records, which connect a student to a course.", "The repeated lookup involves a single related object, so check how Django can join that relationship while fetching enrollments.", "Use the relationship field on the enrollment queryset to load the student data efficiently."],
			"source": "Django 6.1 Docs (select_related)"
		}
	},
	{
		"floor": 2,
		"floor_name": "2nd Floor",
		"target_node": "NPCKennaLouisaArizobal",
		"npc_name": "Kenna Louisa Arizobal",
		"mission_text": "Help Kenna Louisa Arizobal (2nd Floor)",
		"alert_text": "SLACK (Floor 2): Kenna hit a NameError in views.py!",
		"dialogue": [
			{"name": "Kenna Louisa Arizobal", "text": "Uh oh — I resolved a merge conflict on Floor 2 and accidentally deleted the StudentRosterSerializer import!"},
			{"name": "Kenna Louisa Arizobal", "text": "Staging is throwing NameError on every roster request. Help me restore that import!"}
		],
		"challenge": {
			"id": "shift_field_f2_import",
			"title": "HOTFIX: Restore Serializer Import",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from rest_framework.decorators import api_view",
				"from rest_framework.response import Response",
				"# HOTFIX: Import StudentRosterSerializer from .serializers",
				""
			],
			"mission_steps": ["**Restore the missing dependency:** Add the [b]top-level[/b] import of [b]StudentRosterSerializer[/b] from [b].serializers[/b] in [b]views.py[/b]."],
			"interactive_steps": [
			{"id": "serializer_import", "title": "Restore the missing dependency", "description": "Add the [b]top-level[/b] import of [b]StudentRosterSerializer[/b] from [b].serializers[/b] in [b]views.py[/b].", "trigger": "code_contains", "validator_value": "from\\s+\\.serializers\\s+import\\s+[^\\n]*\\bStudentRosterSerializer\\b", "validator_file": "views.py", "hints": ["The NameError names a class that views.py needs to import.", "The class lives in the app's serializers module.", "Add a top-level import for StudentRosterSerializer from .serializers."]},
			],
			"hints": ["A NameError means the module refers to a name that is not currently defined.", "Trace the missing name to the app module that already defines the roster serializer.", "Restore the module-level dependency so the view can use the existing serializer."],
			"source": "Python Module Imports"
		}
	},
	{
		"floor": 3,
		"floor_name": "3rd Floor",
		"target_node": "ServerRackInteractable",
		"npc_name": "Server Rack Console",
		"mission_text": "Fix Server Rack (3rd Floor)",
		"alert_text": "SLACK (Floor 3): Server Rack throwing HTTP 500 — unapplied migrations!",
		"dialogue": [
			{"name": "Divino Cinaon", "text": "Floor 3 staging rack is throwing ProgrammingError: column does not exist!"},
			{"name": "Divino Cinaon", "text": "Hit the Server Rack console and apply pending Django migrations!"}
		],
		"challenge": {
			"id": "shift_field_f3_migrate",
			"title": "HOTFIX: Apply Pending Migrations",
			"topic": "python",
			"type": "terminal",
			"file_name": "terminal.py",
			"code_lines": [
				"# ProgrammingError: relation/column does not exist",
				"# Apply pending Django migrations now:"
			],
			"mission_steps": ["**Enter the migration command:** From the project directory, run Django's command to apply the pending migrations to the database."],
			"interactive_steps": [
			{"id": "migrate_command", "title": "Enter the migration command", "description": "From the project directory, run Django's command to apply the pending migrations to the database.", "trigger": "terminal_input_matches", "validator_value": "^(?:python|python3|py)\\s+manage\\.py\\s+migrate$", "hints": ["The failure says the database schema is behind the code.", "Django's management script has a command for applying migrations.", "Choose the command that applies pending migrations; the interpreter may be python, python3, or py."]},
			],
			"hints": ["The application expects a database schema that has not yet been applied.", "Django's project management script includes a command for applying pending schema changes.", "Run that migration command from the project directory using a supported Python launcher."],
			"source": "Django 6.1 Docs (Migrations)"
		}
	},
	{
		"floor": 3,
		"floor_name": "3rd Floor",
		"target_node": "ServerRackInteractable",
		"npc_name": "Server Rack Console",
		"mission_text": "Restart & Check Server Rack (3rd Floor)",
		"alert_text": "SLACK (Floor 3): Server Rack failed Django deploy check!",
		"dialogue": [
			{"name": "Divino Cinaon", "text": "The Server Rack on Floor 3 is flagging a deployment configuration warning again!"},
			{"name": "Divino Cinaon", "text": "Run Django's system check on the Server Rack console."}
		],
		"challenge": {
			"id": "shift_field_f3_check",
			"title": "HOTFIX: Run Django System Check",
			"topic": "python",
			"type": "terminal",
			"file_name": "terminal.py",
			"code_lines": [
				"# Staging rack flagged a config issue",
				"# Run Django's built-in check command:"
			],
			"mission_steps": ["**Enter the project check command:** From the project directory, run Django's built-in configuration check."],
			"interactive_steps": [
			{"id": "check_command", "title": "Enter the project check command", "description": "From the project directory, run Django's built-in configuration check.", "trigger": "terminal_input_matches", "validator_value": "^(?:python|python3|py)\\s+manage\\.py\\s+check$", "hints": ["This is a configuration warning, not a database schema error.", "Django provides a management command that checks a project without applying changes.", "Use manage.py with Django's system check command; python, python3, and py are supported launchers."]},
			],
			"hints": ["This incident reports a configuration issue; it does not ask you to change the database.", "Django can inspect project configuration without applying migrations or modifying data.", "Use the system-check management command from the project directory."],
			"source": "Django 6.1 Docs (manage.py check)"
		}
	},
	{
		"floor": 1,
		"floor_name": "Ground Floor",
		"target_node": "NPCMarioEllanCruz",
		"npc_name": "Mario Ellan Cruz",
		"mission_text": "Help Mario Ellan Cruz (Ground Floor)",
		"alert_text": "SLACK (Floor 1): Mario reports duplicate kiosk check-ins!",
		"dialogue": [
			{"name": "Mario Ellan Cruz", "text": "Ground Floor check-in is showing inactive students again!"},
			{"name": "Mario Ellan Cruz", "text": "Can you filter Student.objects by is_active=True?"}
		],
		"challenge": {
			"id": "shift_field_f1_active",
			"title": "HOTFIX: Filter Active Kiosk Check-ins",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from .models import Student",
				"",
				"def kiosk_active_students():",
				"    # HOTFIX: Filter active students only",
				"    return "
			],
			"mission_steps": ["**Locate the active check-in query:** Keep the queryset inside [b]kiosk_active_students()[/b].", "**Filter out inactive records:** Add a Boolean filter for the active state."],
			"interactive_steps": [
			{"id": "active_function", "title": "Locate the active check-in query", "description": "Keep the queryset inside [b]kiosk_active_students()[/b].", "trigger": "code_contains", "validator_value": "def\\s+kiosk_active_students\\s*\\(", "validator_file": "views.py", "hints": ["The query belongs in the existing kiosk function.", "Find the function responsible for kiosk check-ins.", "Use kiosk_active_students() and keep the queryset return indented in its body."]},
			{"id": "active_filter", "title": "Filter out inactive records", "description": "Add a Boolean filter for the active state.", "trigger": "code_contains", "validator_value": "filter", "validator_file": "views.py", "hints": ["QuerySets can narrow records before returning them.", "Filter on the model field that stores whether a student is active.", "Use filter() with is_active set to True on Student.objects."]},
			],
			"hints": ["The kiosk should show only students whose active status is enabled.", "Narrow the Student queryset using the Boolean field that records active status.", "Keep the active-only queryset inside the existing kiosk check-in function and return it."],
			"source": "Django 6.1 Docs (QuerySets)"
		}
	}
]

static func get_difficulty_config(difficulty: String) -> Dictionary:
	return DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG["medium"]).duplicate(true)

static func _pool_for_difficulty(difficulty: String, day: int) -> Array:
	var pool: Array = []
	match difficulty:
		"easy":
			pool = EASY_TICKETS.duplicate(true)
		"hard":
			pool = HARD_TICKETS.duplicate(true) + MEDIUM_TICKETS.slice(0, 2)
		_:
			pool = MEDIUM_TICKETS.duplicate(true) + EASY_TICKETS.slice(0, 2)
	var offset := maxi(0, day - 1) % maxi(1, pool.size())
	var rotated: Array = []
	for i in range(pool.size()):
		rotated.append(pool[(i + offset) % pool.size()])
	return rotated

static func build_gethub_tickets_for_difficulty(difficulty: String, day: int, ticket_count: int, done_count: int = 0) -> Array[Resource]:
	var pool := _pool_for_difficulty(difficulty, day)
	var batch: Array[Resource] = []
	var base_issue := 200 + maxi(0, day - 1) * 5
	var reporters := [
		["Celestina Balon", "QA Lead", "High"],
		["Kenna Louisa Arizobal", "Senior Backend Dev", "High"],
		["Mario Ellan Cruz", "Tech Lead", "Normal"],
		["Divino Cinaon", "DevOps Lead", "Critical"]
	]
	for slot in range(ticket_count):
		var raw: Dictionary = pool[slot % pool.size()]
		var rep: Array = reporters[slot % reporters.size()]
		var ticket := GetHubTicketScript.new()
		ticket.issue_number = base_issue + slot + 1
		if difficulty in ["easy", "medium", "hard"]:
			ticket.challenge_id_override = str(raw.get("id", ""))
		ticket.title = str(raw.get("title", "Django Ticket"))
		ticket.reporter_name = rep[0]
		ticket.reporter_role = rep[1]
		ticket.priority = rep[2]
		ticket.initial_status = "Closed" if slot < done_count else "Open"
		ticket.labels = PackedStringArray(["django", difficulty, "on-call", "day-%d" % day])
		var steps: Array = raw.get("mission_steps", [])
		ticket.description = str(steps[1]) if steps.size() > 1 else "Resolve this tracked Django production issue."
		ticket.reproduction_steps = PackedStringArray([
			"Open %s in the IDE." % str(raw.get("file_name", "views.py")),
			str(steps[0]) if steps.size() > 0 else "Apply the Django fix.",
			"Run checks and submit to QA."
		])
		ticket.acceptance_criteria = PackedStringArray([
			str(raw.get("correct_output", "All checks pass.")),
			"Submit to QA / Close Ticket in GetHub Issues."
		])
		ticket.attachment_heading = "On-Call Sprint (%s) · Day %d · %s" % [difficulty.to_upper(), day, str(raw.get("file_name", "views.py"))]
		ticket.attachment_caption = "Complete all %d tickets in this GetHub batch." % ticket_count
		ticket.challenge_title = str(raw.get("title", "Django Ticket"))
		ticket.challenge_topic = str(raw.get("topic", "python"))
		ticket.challenge_type = str(raw.get("type", "free_type"))
		ticket.challenge_output_type = "terminal"
		ticket.file_name = str(raw.get("file_name", "views.py"))
		ticket.starter_code = "\n".join(raw.get("code_lines", []))
		ticket.project_tree = {
			"djq_portal": {
				"manage.py": "",
				"portal": {
					"models.py": "",
					"views.py": "",
					"serializers.py": "",
					"permissions.py": "",
					"services.py": "",
					"urls.py": "",
					"settings.py": ""
				}
			}
		}
		var expected: Array = raw.get("expected_answers", [])
		ticket.expected_code = str(expected[0]) if not expected.is_empty() else ""
		ticket.extra_expected_answers = PackedStringArray(expected)
		ticket.validation_mode = str(raw.get("validation_mode", ""))
		ticket.solution_code = str(raw.get("solution_code", ""))
		ticket.source = str(raw.get("source", ""))
		var hints: Array = raw.get("hints", [])
		ticket.hint = str(hints[0]) if not hints.is_empty() else ""
		ticket.correct_output = str(raw.get("correct_output", ""))
		ticket.error_output = str(raw.get("error_output", ""))
		ticket.mission_steps = PackedStringArray(steps)
		ticket.interactive_steps.clear()
		for guided_step in raw.get("interactive_steps", []):
			ticket.interactive_steps.append(guided_step)
		batch.append(ticket)
	return batch

static func generate_shift_tasks(difficulty: String, day: int) -> Dictionary:
	var cfg := get_difficulty_config(difficulty)
	var quota: int = int(cfg["quota"])
	var ticket_count: int = int(cfg["ticket_count"])
	var tasks: Array = []

	# Build recurring "Among Us" sequence: Field Tasks + GetHub Ticket Batch + Repeat Field Task(s)
	var f1_a := FIELD_INCIDENTS[0].duplicate(true)
	f1_a["kind"] = "field"
	var f2 := FIELD_INCIDENTS[1].duplicate(true)
	f2["kind"] = "field"
	var f3_a := FIELD_INCIDENTS[2].duplicate(true)
	f3_a["kind"] = "field"
	var f3_b := FIELD_INCIDENTS[3].duplicate(true)
	f3_b["kind"] = "field"
	var f1_b := FIELD_INCIDENTS[4].duplicate(true)
	f1_b["kind"] = "field"

	var gethub_task := {
		"kind": "gethub_batch",
		"floor": 2,
		"floor_name": "2nd Floor (Backend)",
		"target_node": "BackendWorkstation",
		"npc_name": "Backend Desk (2nd Floor)",
		"difficulty": difficulty,
		"ticket_count": ticket_count,
		"mission_text": "Solve %d GetHub Tickets at Backend Desk" % ticket_count,
		"alert_text": "GETHUB: %d new %s Django tickets assigned to your 2nd Floor Backend Desk!" % [ticket_count, difficulty.to_upper()]
	}

	match difficulty:
		"easy":
			tasks = [f1_a, gethub_task, f3_a]
		"hard":
			tasks = [f1_a, f3_a, gethub_task, f3_b]
		_:
			tasks = [f1_a, gethub_task, f2]

	return {
		"difficulty": difficulty,
		"label": cfg["label"],
		"quota": quota,
		"base_per_task": cfg["base_per_task"],
		"clear_bonus": cfg["clear_bonus"],
		"tasks": tasks
	}
