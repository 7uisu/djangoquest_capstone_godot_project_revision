# thesis_challenge_data.gd — Question bank for the 3-panelist Thesis Defense
# Panelist 1 (Cruz): 5 free-type challenges (HTML/CSS + Python)
# Panelist 2 (Santos): 10 rapid-fire MCQs (Models, ORM, Forms) — 20s timer
# Panelist 3 (Reyes): 10 debug/multi-tab challenges (ALL professors) — FINAL BOSS
extends RefCounted
class_name ThesisChallengeData

const PANELIST_SOURCES := {
	1: [
		{"title": "Python virtual environments", "url": "https://www.w3schools.com/django/django_create_environment.php"},
		{"title": "Django installation guide", "url": "https://docs.djangoproject.com/en/6.1/intro/install/"},
		{"title": "W3Schools: Install Django", "url": "https://www.w3schools.com/django/django_install_django.php"},
		{"title": "django-admin startproject", "url": "https://docs.djangoproject.com/en/6.1/ref/django-admin/#startproject"},
		{"title": "W3Schools: Create a project", "url": "https://www.w3schools.com/django/django_create_project.php"},
		{"title": "django-admin startapp", "url": "https://docs.djangoproject.com/en/6.1/ref/django-admin/#startapp"},
		{"title": "W3Schools: Create an app", "url": "https://www.w3schools.com/django/django_create_app.php"},
		{"title": "django-admin runserver", "url": "https://docs.djangoproject.com/en/6.1/ref/django-admin/#runserver"}
	],
	2: [
		{"title": "Django model fields", "url": "https://docs.djangoproject.com/en/6.1/ref/models/fields/"},
		{"title": "W3Schools: Django models", "url": "https://www.w3schools.com/django/django_models.php"},
		{"title": "Django making queries", "url": "https://docs.djangoproject.com/en/6.1/topics/db/queries/"},
		{"title": "W3Schools: QuerySets", "url": "https://www.w3schools.com/django/django_queryset.php"},
		{"title": "Django migrations", "url": "https://docs.djangoproject.com/en/6.1/topics/migrations/"},
		{"title": "Django field lookups", "url": "https://docs.djangoproject.com/en/6.1/ref/models/querysets/#field-lookups"},
		{"title": "W3Schools: QuerySet filter", "url": "https://www.w3schools.com/django/django_queryset_filter.php"},
		{"title": "Django model Meta options", "url": "https://docs.djangoproject.com/en/6.1/ref/models/options/"},
		{"title": "W3Schools: QuerySet order_by", "url": "https://www.w3schools.com/django/django_queryset_orderby.php"},
		{"title": "Django ModelForms", "url": "https://docs.djangoproject.com/en/6.1/topics/forms/modelforms/"},
		{"title": "W3Schools: Django forms", "url": "https://www.w3schools.com/django/django_forms.php"},
		{"title": "Django QuerySet delete", "url": "https://docs.djangoproject.com/en/6.1/ref/models/querysets/#delete"},
		{"title": "W3Schools: Update and delete", "url": "https://www.w3schools.com/django/django_update_model.php"},
		{"title": "Django related objects", "url": "https://docs.djangoproject.com/en/6.1/ref/models/relations/"},
		{"title": "Django admin site", "url": "https://docs.djangoproject.com/en/6.1/ref/contrib/admin/"},
		{"title": "W3Schools: Django admin", "url": "https://www.w3schools.com/django/django_admin.php"}
	],
	3: [
		{"title": "Django template language", "url": "https://docs.djangoproject.com/en/6.1/topics/templates/"},
		{"title": "W3Schools: Django templates", "url": "https://www.w3schools.com/django/django_templates.php"},
		{"title": "Django migrations", "url": "https://docs.djangoproject.com/en/6.1/topics/migrations/"},
		{"title": "W3Schools: Django models", "url": "https://www.w3schools.com/django/django_models.php"},
		{"title": "Django INSTALLED_APPS setting", "url": "https://docs.djangoproject.com/en/6.1/ref/settings/#installed-apps"},
		{"title": "W3Schools: Create a Django app", "url": "https://www.w3schools.com/django/django_create_app.php"},
		{"title": "Django URL dispatcher", "url": "https://docs.djangoproject.com/en/6.1/topics/http/urls/"},
		{"title": "Django models", "url": "https://docs.djangoproject.com/en/6.1/topics/db/models/"},
		{"title": "Django making queries", "url": "https://docs.djangoproject.com/en/6.1/topics/db/queries/"},
		{"title": "Django shortcuts: render()", "url": "https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/"},
		{"title": "W3Schools: Django views", "url": "https://www.w3schools.com/django/django_views.php"},
		{"title": "Django login_required decorator", "url": "https://docs.djangoproject.com/en/6.1/topics/auth/default/#the-login-required-decorator"},
		{"title": "Django REST Framework function-based views", "url": "https://www.django-rest-framework.org/api-guide/views/#function-based-views"},
		{"title": "W3Schools: Django REST Framework", "url": "https://www.w3schools.com/django/django_rest.php"},
		{"title": "Django REST Framework TokenAuthentication", "url": "https://www.django-rest-framework.org/api-guide/authentication/#tokenauthentication"}
	]
}

static func get_challenges(panelist_index: int) -> Array:
	var list: Array = []
	match panelist_index:
		1: list = _panelist_1_challenges()
		2: list = _panelist_2_challenges()
		3: list = _panelist_3_challenges()
		_: return []
	return list

# ═══════════════════════════════════════════════════════════════════════════════
# PANELIST 1 — Cruz (The Setup Specialist): 5 Free-Type (Django Project Setup)
# ═══════════════════════════════════════════════════════════════════════════════

static func _panelist_1_challenges() -> Array:
	return [
		{
			"id": "thesis_p1_ch1",
			"title": "Create Virtual Environment",
			"type": "free_type", "topic": "python",
			"file_name": "terminal",
			"code_lines": [
				"$ # Step 1: Create a Python virtual environment",
				"$ # The virtual environment should be named 'venv'",
				"$ # Use the venv module:",
			],
			"mission_steps": [
				"Create an isolated Python environment with the requested folder name [b]venv[/b].",
			],
			"interactive_steps": [
				{"title": "Choose the Python interpreter", "description": "Start with a Python interpreter: [b]python[/b], [b]python3[/b], or [b]py[/b].", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\b", "hints": ["A Python interpreter command starts this task.", "Check which interpreter names this terminal accepts.", "Begin with `python`, `python3`, or `py`."]},
				{"title": "Use the environment module", "description": "Use Python's [b]-m[/b] option to run the standard-library [b]venv[/b] module.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+-m\\s+venv\\b", "hints": ["Python can run a module with its `-m` option.", "The module is named for virtual environments.", "After the interpreter, use `-m venv`."]},
				{"title": "Name the environment", "description": "Name the new environment folder [b]venv[/b].", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+-m\\s+venv\\s+venv$", "hints": ["The final command argument names the environment folder.", "Use the conventional name requested by this task.", "The requested folder name is `venv`." ]},
			],
			"hints": ["An isolated environment keeps this project's packages separate from other Python work.", "Python includes a standard-library module for creating that environment.", "The command needs an interpreter, the module-run option, and the requested folder name."],
			"placeholder": "$ ",
			"expected_answers": [
				"python -m venv venv",
				"python3 -m venv venv",
				"py -m venv venv",
			],
			"correct_output": "✅ Virtual environment 'venv' created!",
			"error_output": "❌ Incorrect. Review the Python venv module command.",
			"show_output": true,
			"output_type": "terminal",
			"timed": true, "time_limit": 30,
		},
		{
			"id": "thesis_p1_ch2",
			"title": "Install Django",
			"type": "free_type", "topic": "python",
			"file_name": "terminal",
			"code_lines": [
				"$ # Step 2: Install Django using pip",
				"$ # Your virtual environment is already activated",
				"$ (venv) $ ",
			],
			"mission_steps": [
				"Install the [b]Django[/b] framework into the active virtual environment.",
			],
			"interactive_steps": [
				{"title": "Choose the package installer", "description": "Use the active environment's [b]pip[/b] installer (or invoke pip through Python).", "trigger": "terminal_input_matches", "validator_value": "(?i)^(pip3?|python(3)?\\s+-m\\s+pip|py\\s+-m\\s+pip)\\b", "hints": ["Python packages are installed with Python's package installer.", "You can call pip directly or through Python.", "Start with `pip`, `pip3`, or `python -m pip`."]},
				{"title": "Name the framework", "description": "Choose the [b]install[/b] action and specify the [b]Django[/b] package.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(pip3?|python(3)?\\s+-m\\s+pip|py\\s+-m\\s+pip)\\s+install\\s+django$", "hints": ["The installer needs an install action and a package name.", "The package is the web framework used in this defense.", "Use the package name `django` after `install`." ]},
			],
			"hints": ["The virtual environment is already active for this task.", "Use pip's package installation action.", "Install the package named `django`."],
			"placeholder": "$ ",
			"expected_answers": [
				"pip install django",
				"pip3 install django",
				"pip install Django",
				"pip3 install Django",
				"python -m pip install django",
				"python3 -m pip install django",
				"py -m pip install django",
			],
			"correct_output": "✅ Successfully installed Django!",
			"error_output": "❌ Incorrect. Review the pip install command.",
			"show_output": true,
			"output_type": "terminal",
			"timed": true, "time_limit": 30,
		},
		{
			"id": "thesis_p1_ch3",
			"title": "Create Django Project",
			"type": "free_type", "topic": "python",
			"file_name": "terminal",
			"code_lines": [
				"$ # Step 3: Create a new Django project",
				"$ # The project should be called 'mysite'",
				"$ (venv) $ ",
			],
			"mission_steps": [
				"Create a Django project named [b]mysite[/b].",
			],
			"interactive_steps": [
				{"title": "Choose Django's project tool", "description": "Choose Django's [b]startproject[/b] command-line action.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(django-admin\\s+startproject|python(3)?\\s+-m\\s+django\\s+startproject|py\\s+-m\\s+django\\s+startproject)\\b", "hints": ["Django provides a command-line tool for project setup.", "The action creates a project rather than an app.", "Use `django-admin` or Django's `startproject` module command."]},
				{"title": "Set the project name", "description": "Use the requested project identifier [b]mysite[/b].", "trigger": "terminal_input_matches", "validator_value": "(?i)^(django-admin\\s+startproject|python(3)?\\s+-m\\s+django\\s+startproject|py\\s+-m\\s+django\\s+startproject)\\s+mysite$", "hints": ["The project name follows the creation action.", "Use the project identifier given in the task context.", "The requested name is `mysite`." ]},
			],
			"hints": ["This action creates a project scaffold.", "Use Django's command-line project creation action.", "Supply the requested project name `mysite`."],
			"placeholder": "$ ",
			"expected_answers": [
				"django-admin startproject mysite",
				"python -m django startproject mysite",
				"python3 -m django startproject mysite",
				"py -m django startproject mysite",
			],
			"correct_output": "✅ Project 'mysite' created!",
			"error_output": "❌ Incorrect. Review the django-admin startproject command.",
			"show_output": true,
			"output_type": "terminal",
			"timed": true, "time_limit": 30,
		},
		{
			"id": "thesis_p1_ch4",
			"title": "Create Django App",
			"type": "free_type", "topic": "python",
			"file_name": "terminal",
			"code_lines": [
				"$ # Step 4: Create a new Django app inside the project",
				"$ # The app should be called 'blog'",
				"$ (venv) mysite/ $ ",
			],
			"mission_steps": [
				"Create the [b]blog[/b] application inside the current Django project.",
			],
			"interactive_steps": [
				{"title": "Use the project management script", "description": "Run [b]manage.py[/b] from the project directory shown in the prompt.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+manage\\.py\\b", "hints": ["The project includes a Python management script.", "Run it through a Python interpreter from the shown project directory.", "Begin with a Python command followed by `manage.py`." ]},
				{"title": "Choose app creation", "description": "Choose the [b]startapp[/b] action that creates an application package.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+manage\\.py\\s+startapp\\b", "hints": ["Django distinguishes creating an app from creating a project.", "Use the management action for creating an app.", "The action is `startapp`." ]},
				{"title": "Name the application", "description": "Use [b]blog[/b] as the app name.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+manage\\.py\\s+startapp\\s+blog$", "hints": ["The app name follows the creation action.", "Use the app identifier in the task context.", "The requested app name is `blog`." ]},
			],
			"hints": ["This task creates an app inside the existing project.", "Use the project's `manage.py` and the app-creation action.", "Finish with the requested app name `blog`."],
			"placeholder": "$ ",
			"expected_answers": [
				"python manage.py startapp blog",
				"python3 manage.py startapp blog",
				"py manage.py startapp blog",
			],
			"correct_output": "✅ App 'blog' created!",
			"error_output": "❌ Incorrect. Review the manage.py startapp command.",
			"show_output": true,
			"output_type": "terminal",
			"timed": true, "time_limit": 30,
		},
		{
			"id": "thesis_p1_ch5",
			"title": "Run Development Server",
			"type": "free_type", "topic": "python",
			"file_name": "terminal",
			"code_lines": [
				"$ # Step 5: Start the Django development server",
				"$ # Run the built-in server to see your project",
				"$ (venv) mysite/ $ ",
			],
			"mission_steps": [
				"Start the project's local [b]development server[/b].",
			],
			"interactive_steps": [
				{"title": "Use the project management script", "description": "Run [b]manage.py[/b] from the project directory shown in the prompt.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+manage\\.py\\b", "hints": ["The project includes a Python management script.", "Run it through the active Python interpreter.", "Begin with a Python command followed by `manage.py`." ]},
				{"title": "Choose the development server", "description": "Choose Django's built-in [b]runserver[/b] action.", "trigger": "terminal_input_matches", "validator_value": "(?i)^(python|python3|py)\\s+manage\\.py\\s+runserver$", "hints": ["Django includes a local server for development.", "Use the management action associated with running that server.", "The action is `runserver`." ]},
			],
			"hints": ["This project can run a local development server.", "Start it through the project's `manage.py` script.", "Use Django's built-in `runserver` action."],
			"placeholder": "$ ",
			"expected_answers": [
				"python manage.py runserver",
				"python3 manage.py runserver",
				"py manage.py runserver",
			],
			"correct_output": "✅ Server running at http://127.0.0.1:8000/",
			"error_output": "❌ Incorrect. Review the manage.py runserver command.",
			"show_output": true,
			"output_type": "terminal",
			"timed": true, "time_limit": 30,
		},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PANELIST 2 — Santos (The Data Tester): 10 Rapid-Fire MCQs (20s timer)
# ═══════════════════════════════════════════════════════════════════════════════

static func _panelist_2_challenges() -> Array:
	return [
		{
			"id": "thesis_p2_ch1",
			"title": "Django Model Field",
			"type": "predict_output", "topic": "python",
			"file_name": "models.py",
			"code_lines": ["# Which field stores text with a max_length?"],
			"mission_steps": ["Choose the field for [b]bounded text[/b] that supports [b]maximum length[/b]."],
			"options": [
				{"text": "A. CharField", "correct": true},
				{"text": "B. TextField", "correct": false},
				{"text": "C. IntegerField", "correct": false},
				{"text": "D. BooleanField", "correct": false},
			],
			"interactive_steps": [{"title": "Choose the model field", "description": "Use the [b]bounded text[/b] and [b]maximum length[/b] requirements to distinguish the field options.", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["Recall which model field stores short text rather than long-form text or non-text values.", "Check which text field declaration accepts a max_length argument.", "Choose the field whose constructor includes max_length for bounded strings."]}],
			"correct_output": "CharField stores text with max_length!",
			"error_output": "❌ Incorrect. This choice does not match the requested bounded text storage. Compare the text field options and their max_length behavior.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch2",
			"title": "ORM Query",
			"type": "predict_output", "topic": "python",
			"file_name": "views.py",
			"code_lines": ["# How do you get ALL objects from a model?"],
			"mission_steps": ["Choose the manager method that returns a [b]QuerySet[/b] containing [b]every row[/b]."],
			"options": [
				{"text": "A. Model.objects.filter(pk=1)", "correct": false},
				{"text": "B. Model.objects.all()", "correct": true},
				{"text": "C. Model.objects.get()", "correct": false},
				{"text": "D. Model.objects.values()", "correct": false},
			],
			"interactive_steps": [{"title": "Select the full-table query", "description": "Choose the method that returns [b]all model rows[/b] without narrowing or reshaping them.", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["Distinguish a collection of model rows from one matching object or a values-only result.", "Look for the manager method whose purpose is to retrieve the full collection without conditions.", "The required result is a QuerySet for all rows, with no filter arguments."]}],
			"correct_output": ".all() returns a QuerySet of all rows!",
			"error_output": "❌ Incorrect. Your choice does not describe an unfiltered collection of rows. Check whether it returns one object, selected values, or a QuerySet for the full table.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch3",
			"title": "Django Migration",
			"type": "predict_output", "topic": "python",
			"file_name": "manage.py",
			"code_lines": ["# Which command creates migration files?"],
			"mission_steps": ["Choose the command that [b]writes migration files[/b] from model changes, rather than applying them."],
			"options": [
				{"text": "A. python manage.py migrate", "correct": false},
				{"text": "B. python manage.py makemigrations", "correct": true},
				{"text": "C. python manage.py runserver", "correct": false},
				{"text": "D. python manage.py createsuperuser", "correct": false},
			],
			"interactive_steps": [{"title": "Choose the migration-generation command", "description": "Separate [b]creating migration files[/b] from [b]applying them to the database[/b].", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["Django uses separate commands for preparing schema changes and executing them.", "The task asks for a file-generation step, before any database update.", "Choose the manage.py command whose name means making migrations, not migrating the database."]}],
			"correct_output": "makemigrations creates the migration files!",
			"error_output": "❌ Incorrect. This command does not generate migration files. Separate the step that creates them from the later step that applies them to the database.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch4",
			"title": "Foreign Key",
			"type": "predict_output", "topic": "python",
			"file_name": "models.py",
			"code_lines": ["# What does ForeignKey create?"],
			"mission_steps": ["Determine how many [b]child rows[/b] can point to [b]one parent[/b] through a [b]ForeignKey[/b]."],
			"options": [
				{"text": "A. Many-to-Many", "correct": false},
				{"text": "B. One-to-One", "correct": false},
				{"text": "C. Many-to-One", "correct": true},
				{"text": "D. No relationship", "correct": false},
			],
			"interactive_steps": [{"title": "Identify the relationship cardinality", "description": "Consider how many [b]child rows[/b] can reference [b]one parent[/b] through a [b]ForeignKey[/b].", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["Think about which side stores the foreign key column.", "One record on the referenced side can be linked from multiple records on the side containing the key.", "Describe the cardinality from many child records to one referenced parent."]}],
			"correct_output": "ForeignKey = Many-to-One relationship!",
			"error_output": "❌ Incorrect. Recheck the relationship's direction: each child row stores one foreign key, while multiple child rows may refer to the same parent.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch5",
			"title": "QuerySet Filter",
			"type": "predict_output", "topic": "python",
			"file_name": "views.py",
			"code_lines": ["# Filter posts where title contains 'Django'?"],
			"mission_steps": ["Choose a QuerySet condition for a [b]title containing[/b] the given text, not only an exact title."],
			"options": [
				{"text": "A. Post.objects.filter(title__contains='Django')", "correct": true},
				{"text": "B. Post.objects.get(title='Django')", "correct": false},
				{"text": "C. Post.objects.filter(title='Django')", "correct": false},
				{"text": "D. Post.objects.all(title__contains='Django')", "correct": false},
			],
			"interactive_steps": [{"title": "Choose the partial-title lookup", "description": "Match a [b]substring in the title[/b], not only an exact title value.", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["Django field lookups are added to a field name in a filter condition.", "The title may contain other text before or after the requested word, so exact equality is too narrow.", "Use the lookup suffix that means the field value contains the supplied substring."]}],
			"correct_output": "title__contains is the correct lookup!",
			"error_output": "❌ Incorrect. The task asks for a partial title match. Check whether your choice applies a text lookup or compares the whole title for exact equality.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch6",
			"title": "Model Meta",
			"type": "predict_output", "topic": "python",
			"file_name": "models.py",
			"code_lines": ["# What does class Meta: ordering = ['-created'] do?"],
			"mission_steps": ["Read the [b]leading sign[/b] in the ordering field and identify the [b]sort direction[/b]."],
			"options": [
				{"text": "A. Orders by created ascending", "correct": false},
				{"text": "B. Orders by created descending", "correct": true},
				{"text": "C. Filters by created date", "correct": false},
				{"text": "D. Groups by created date", "correct": false},
			],
			"interactive_steps": [{"title": "Read the ordering direction", "description": "Interpret the [b]leading sign[/b] on the field used by Meta.ordering.", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["This option is about the direction records are sorted, not which records are included.", "Compare the field name with and without a leading minus sign.", "In Django ordering, a leading minus reverses the field's default ascending order."]}],
			"correct_output": "The '-' prefix means descending order!",
			"error_output": "❌ Incorrect. `Meta.ordering` controls sort direction here; the leading minus sign does not filter or group records. Recheck which direction it requests.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch7",
			"title": "Django Forms",
			"type": "predict_output", "topic": "python",
			"file_name": "forms.py",
			"code_lines": ["# Which class creates a form from a model?"],
			"mission_steps": ["Choose the form base class that builds fields from a Django [b]model[/b]."],
			"options": [
				{"text": "A. forms.Form", "correct": false},
				{"text": "B. forms.ModelForm", "correct": true},
				{"text": "C. forms.BaseForm", "correct": false},
				{"text": "D. models.Form", "correct": false},
			],
			"interactive_steps": [{"title": "Choose the model-backed form base", "description": "Find the form class designed to build fields from a Django [b]model[/b].", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["A regular Form defines its fields directly; this task asks for fields derived from a model.", "Look for the Django form class whose name signals that it is connected to a model.", "The relevant base class combines `Model` with Django's `Form` type."]}],
			"correct_output": "ModelForm auto-generates fields from a model!",
			"error_output": "❌ Incorrect. The task asks for model-backed generated fields. Compare a manually declared form with the form base class designed around a model.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch8",
			"title": "ORM Delete",
			"type": "predict_output", "topic": "python",
			"file_name": "views.py",
			"code_lines": ["# How do you delete a single object?"],
			"mission_steps": ["Choose the Django [b]model-instance operation[/b] that deletes this [b]single object[/b]."],
			"options": [
				{"text": "A. obj.remove()", "correct": false},
				{"text": "B. obj.destroy()", "correct": false},
				{"text": "C. obj.delete()", "correct": true},
				{"text": "D. Model.objects.remove(obj)", "correct": false},
			],
			"interactive_steps": [{"title": "Select the instance deletion operation", "description": "Choose the Django model-instance operation for deleting this [b]single saved object[/b].", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["The question is about an existing model instance, not removing an item from a Python list.", "Use the operation Django's model API provides on the object itself.", "The instance method is named for the action it performs on the database record."]}],
			"correct_output": ".delete() removes the object from the DB!",
			"error_output": "❌ Incorrect. This is not the model instance's deletion operation. Check the methods Django provides on a saved model object rather than list or manager removal names.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch9",
			"title": "ManyToManyField",
			"type": "predict_output", "topic": "python",
			"file_name": "models.py",
			"code_lines": ["# Given a saved object and tag, how do you link them through a ManyToMany field?"],
			"mission_steps": ["For a [b]ManyToMany field[/b], choose the [b]related-manager operation[/b] that [b]adds a link[/b] without replacing the relation manager."],
			"options": [
				{"text": "A. obj.tags.append(tag)", "correct": false},
				{"text": "B. obj.tags.add(tag)", "correct": true},
				{"text": "C. obj.tags.push(tag)", "correct": false},
				{"text": "D. obj.tags = tag", "correct": false},
			],
			"interactive_steps": [{"title": "Add the many-to-many link", "description": "For a [b]ManyToMany field[/b], choose the operation that [b]links a saved tag[/b] without replacing the relation manager.", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["ManyToMany fields expose a manager for changing their related objects.", "Use the manager operation intended to add a relationship while preserving any existing links.", "Look for the related-manager method whose name means adding a related object."]}],
			"correct_output": ".add() is the M2M method!",
			"error_output": "❌ Incorrect. A ManyToMany relation uses Django's related manager; it is not a Python list to append to or a field to replace with one object.",
			"timed": true, "time_limit": 20,
		},
		{
			"id": "thesis_p2_ch10",
			"title": "Django Admin",
			"type": "predict_output", "topic": "python",
			"file_name": "admin.py",
			"code_lines": ["# How do you register a model in Django admin?"],
			"mission_steps": ["Choose the call that [b]registers the model[/b] through Django's [b]admin site[/b]."],
			"options": [
				{"text": "A. admin.register(MyModel)", "correct": false},
				{"text": "B. admin.site.register(MyModel)", "correct": true},
				{"text": "C. MyModel.register(admin)", "correct": false},
				{"text": "D. admin.add(MyModel)", "correct": false},
			],
			"interactive_steps": [{"title": "Register the model with the admin site", "description": "Choose the admin-site call that adds the model class to its registry.", "trigger": "answer_submitted", "validator_value": "correct", "hints": ["Model registration happens in admin.py through Django's admin API.", "The registry is exposed by the admin site object, rather than the admin module itself or the model class.", "Select the admin-site method that accepts the model class to add it to the site."]}],
			"correct_output": "admin.site.register() is correct!",
			"error_output": "❌ Incorrect. Django's model registry belongs to the admin site object. Check which choice calls its registration API with the model class.",
			"timed": true, "time_limit": 20,
		},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PANELIST 3 — Reyes (The System Debugger): 10 Debug + Multi-Tab (FINAL BOSS)
# ═══════════════════════════════════════════════════════════════════════════════

static func _panelist_3_challenges() -> Array:
	return [
		# ── CH1: Django Template For Loop ──
		{
			"id": "thesis_p3_ch1",
			"title": "Template For Loop",
			"type": "free_type", "topic": "html",
			"file_name": "blog_list.html",
			"code_lines": [
				"<ul>",
				"  <!-- Loop through the 'posts' list and display each post title -->",
				"</ul>",
			],
			"mission_steps": [
				"In [b]blog_list.html[/b], loop over the [b]posts[/b] collection.",
				"Inside the loop, render each [b]post.title[/b] as a [b]list item[/b].",
				"Close the template loop after its [b]list item[/b] content.",
			],
			"interactive_steps": [
				{"title": "Start iterating over posts", "description": "Add an opening template loop for the provided [b]posts[/b] collection.", "trigger": "code_contains", "validator_value": "\\{%\\s*for\\s+post\\s+in\\s+posts\\s*%\\}", "hints": ["Django templates use block tags to control repetition.", "A for tag names one item and the collection it reads from.", "Use the `for` block form and choose a singular item name with the provided collection."]},
				{"title": "Display each title", "description": "Place [b]post.title[/b] inside an HTML [b]list item[/b].", "trigger": "code_contains", "validator_value": "<li>\\s*\\{\\{\\s*post\\.title\\s*\\}\\}\\s*</li>", "hints": ["The loop variable represents one post at a time.", "Django variable tags print an object's attribute.", "Use the loop item and its title attribute inside the list item's content."]},
				{"title": "Close the template loop", "description": "Add the matching closing tag after the repeated [b]list item[/b].", "trigger": "code_contains", "validator_value": "\\{%\\s*endfor\\s*%\\}", "hints": ["Template control blocks need a matching close tag.", "The loop's closing tag comes after its repeated content.", "Use Django's closing tag for a for block."]}
			],
			"placeholder": "Type the template tag...",
			"expected_answers": [
				"{% for post in posts %}\n    <li>{{ post.title }}</li>\n{% endfor %}",
			],
			"validation_mode": "server_ast",
			"solution_code": "<ul>\n    {% for post in posts %}\n        <li>{{ post.title }}</li>\n    {% endfor %}\n</ul>",
			"correct_output": "✅ Template loop rendered!",
			"error_output": "❌ Incorrect. Review Django template for loop syntax.",
			"show_output": true,
			"output_type": "browser",
			"timed": false,
		},
		# ── CH2: Django Migrations ──
		{
			"id": "thesis_p3_ch2",
			"title": "Run Migrations",
			"type": "free_type", "topic": "python",
			"file_name": "terminal",
			"code_lines": [
				"$ # Your models have changed. Apply the changes to the database.",
				"$ # First, generate the migration files:",
				"$ (venv) mysite/ $",
			],
			"mission_steps": [
				"At the project prompt, [b]create migration files[/b] for the model changes.",
			],
			"interactive_steps": [{"title": "Generate migration files", "description": "Enter a Django management command to [b]create migration files[/b].", "trigger": "code_contains", "validator_value": "\\b(python|python3|py)\\s+manage\\.py\\s+makemigrations\\b", "hints": ["Django project tasks are run through the project's management script.", "Choose the command that creates migration files; applying them is a separate step.", "Use a Python launcher followed by `manage.py` and Django's migration-generation action."]}],
			"placeholder": "$ ",
			"expected_answers": [
				"python manage.py makemigrations",
				"python3 manage.py makemigrations",
				"py manage.py makemigrations",
			],
			"correct_output": "✅ Migrations created!",
			"error_output": "❌ Incorrect. Review the manage.py makemigrations command.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH3: runserver + INSTALLED_APPS debug (Prof View) ──
		{
			"id": "thesis_p3_ch3",
			"title": "INSTALLED_APPS Fix",
			"type": "free_type", "topic": "python",
			"file_name": "settings.py",
			"code_lines": [
				"INSTALLED_APPS = [",
				"    'django.contrib.admin',",
				"    'django.contrib.auth',",
				"    'django.contrib.contenttypes',",
				"    'django.contrib.sessions',",
				"    # BUG: the app's explicit AppConfig path is missing",
				"]",
			],
			"mission_steps": [
				"In [b]settings.py[/b], add the blog app's configuration path to [b]INSTALLED_APPS[/b].",
				"Use [b]blog.apps.BlogConfig[/b] as a list item and keep the list syntax valid.",
			],
			"interactive_steps": [{"title": "Register the blog configuration", "description": "Add the blog AppConfig path as an item in [b]INSTALLED_APPS[/b] in [b]settings.py[/b].", "trigger": "code_contains", "validator_value": "['\"]blog\\.apps\\.BlogConfig['\"]", "hints": ["Django can register an app through its AppConfig class.", "The dotted path starts with the app package and points into apps.py.", "Check the class name declared in blog/apps.py, then add that dotted path as a string list item."]}],
			"placeholder": "Type the missing line...",
			"expected_answers": [
				"    'blog.apps.BlogConfig',",
				"    \"blog.apps.BlogConfig\",",
				"    'blog.apps.BlogConfig'",
				"    \"blog.apps.BlogConfig\"",
			],
			"validation_mode": "server_ast",
			"solution_code": "INSTALLED_APPS = [\n    'django.contrib.admin',\n    'django.contrib.auth',\n    'django.contrib.contenttypes',\n    'django.contrib.sessions',\n    'blog.apps.BlogConfig',\n]",
			"correct_output": "✅ App registered in INSTALLED_APPS!",
			"error_output": "❌ Incorrect. Check the format for registering apps.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH4: URL routing debug (Prof View) ──
		{
			"id": "thesis_p3_ch4",
			"title": "Fix URL Pattern",
			"type": "free_type", "topic": "python",
			"file_name": "urls.py",
			"code_lines": [
				"from django.urls import path",
				"from . import views",
				"",
				"urlpatterns = [",
				"    # BUG: This path is missing the view function",
				"    path('home/', ),",
				"]",
			],
			"mission_steps": [
				"In [b]urls.py[/b], connect the [b]home/[/b] route to the [b]views.home[/b] handler.",
				"Keep the route inside [b]urlpatterns[/b] and preserve valid [b]path()[/b] argument syntax.",
			],
			"replaceable_scaffold_lines": ["path('home/', ),"],
			"interactive_steps": [{"title": "Connect the home route", "description": "Complete the [b]path()[/b] call in [b]urls.py[/b] with the matching view reference.", "trigger": "code_contains", "validator_value": "path\\s*\\(\\s*['\"]home/['\"]\\s*,\\s*views\\.home(?:\\s*,\\s*name\\s*=\\s*['\"]home['\"])?\\s*\\),?", "hints": ["URL patterns pair a route with a view callable.", "The imported views module is already available in this file.", "Use the home route and its handler as the first two path() arguments; a route name is optional."]}],
			"placeholder": "Type the corrected path()...",
			"expected_answers": [
				"path('home/', views.home),",
				"path(\"home/\", views.home),",
				"path('home/', views.home)",
				"path(\"home/\", views.home)",
				"path('home/', views.home, name='home'),",
				"path(\"home/\", views.home, name=\"home\"),",
			],
			"validation_mode": "server_ast",
			"solution_code": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    path('home/', views.home),\n]",
			"accepted_solution_codes": ["from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    path('home/', views.home, name='home'),\n]"],
			"correct_output": "✅ URL pattern fixed!",
			"error_output": "❌ Incorrect. Review URL pattern syntax with path().",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH5: Model definition (Prof Query) ──
		{
			"id": "thesis_p3_ch5",
			"title": "Define a Model",
			"type": "free_type", "topic": "python",
			"file_name": "models.py",
			"code_lines": [
				"from django.db import models",
				"",
				"# Create a model called 'Post' with a CharField 'title' (max 200)",
			],
			"mission_steps": [
				"In [b]models.py[/b], define [b]Post[/b] as a Django model.",
				"Add a [b]title[/b] field that stores text with a maximum length of [b]200[/b] characters.",
			],
			"interactive_steps": [{"title": "Create the model class", "description": "Add [b]Post[/b] as a subclass of Django's model base class.", "trigger": "code_contains", "validator_value": "class\\s+Post\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", "hints": ["Django models are Python classes.", "The class must inherit from Django's model base class.", "Use the imported models module as the base; include a class body."]}, {"title": "Add the title field", "description": "Add a bounded text field named [b]title[/b] inside [b]Post[/b].", "trigger": "code_contains", "validator_value": "title\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*200\\s*\\)", "hints": ["A short title is represented by a character field.", "That field needs a maximum-length setting.", "Set the maximum length to 200 within the field constructor."]}],
			"placeholder": "Type your model...",
			"expected_answers": [
				"class Post(models.Model):\n    title = models.CharField(max_length=200)",
				"class Post(models.Model):\n\ttitle = models.CharField(max_length=200)",
			],
			"validation_mode": "server_ast",
			"solution_code": "from django.db import models\n\nclass Post(models.Model):\n    title = models.CharField(max_length=200)",
			"correct_output": "✅ Model defined correctly!",
			"error_output": "❌ Incorrect. Review model class definition syntax.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH6: ORM queryset debug (Prof Query) ──
		{
			"id": "thesis_p3_ch6",
			"title": "Fix the QuerySet",
			"type": "free_type", "topic": "python",
			"file_name": "views.py",
			"code_lines": [
				"# BUG: This query should get posts where is_published=True",
				"# but the lookup is wrong",
				"posts = Post.objects.filter(is_published='True')",
			],
			"mission_steps": [
				"In [b]views.py[/b], correct the published-status filter so it compares against a [b]Boolean value[/b].",
				"Keep the existing queryset and [b]is_published[/b] field while correcting the value's type.",
			],
			"replaceable_scaffold_lines": ["posts = Post.objects.filter(is_published='True')"],
			"interactive_steps": [{"title": "Use the Boolean field value", "description": "Correct the filter in [b]views.py[/b] without changing the queryset's purpose.", "trigger": "code_contains", "validator_value": "Post\\.objects\\.filter\\s*\\(\\s*is_published\\s*=\\s*True\\s*\\)", "hints": ["The field represents a true/false property.", "Python distinguishes Boolean values from text strings.", "Pass the Boolean literal directly as the filter value, without quotes."]}],
			"placeholder": "Type the corrected filter...",
			"expected_answers": [
				"posts = Post.objects.filter(is_published=True)",
			],
			"validation_mode": "server_ast",
			"solution_code": "posts = Post.objects.filter(is_published=True)",
			"correct_output": "✅ QuerySet fixed! Boolean, not string.",
			"error_output": "❌ Incorrect. Check the data type for boolean parameters.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH7: Multi-tab: models.py + views.py (Prof Query + View) ──
		{
			"id": "thesis_p3_ch7",
			"title": "Wire Model to View",
			"type": "free_type", "topic": "python",
			"files": {
				"models.py": "from django.db import models\n\nclass Article(models.Model):\n    title = models.CharField(max_length=200)\n    body = models.TextField()\n",
				"views.py": "from django.shortcuts import render\n# Import the Article model and create a view that gets all articles\n# BUG: The import is missing and the view is incomplete\n\ndef article_list(request):\n    pass\n",
			},
			"mission_steps": [
				"In [b]views.py[/b], import the [b]Article[/b] model from the current app.",
				"Inside [b]article_list[/b], retrieve all [b]Article[/b] records.",
				"Render [b]articles.html[/b] and provide the records to the template as [b]articles[/b].",
			],
			"interactive_steps": [
				{"title": "Import the model", "description": "Add the [b]Article[/b] model import in [b]views.py[/b].", "trigger": "code_contains", "validator_value": "from\\s+\\.models\\s+import\\s+Article", "validator_file": "views.py", "hints": ["A view must import a model before referring to its class.", "The model is in the current app's models module.", "Use a relative import from `.models` for the Article class."]},
				{"title": "Build the queryset", "description": "Retrieve all [b]Article[/b] records inside [b]article_list[/b].", "trigger": "code_contains", "validator_value": "articles\\s*=\\s*Article\\.objects\\.all\\s*\\(\\s*\\)", "validator_file": "views.py", "hints": ["A model manager provides database query methods.", "This view needs the complete collection, without a filter.", "Use Article's default manager and its all-records method."]},
				{"title": "Pass records to the template", "description": "Return a rendered response using [b]articles.html[/b] and a context entry named [b]articles[/b].", "trigger": "code_contains", "validator_value": "render\\s*\\(\\s*request\\s*,[^,]*articles\\.html[^,]*,\\s*\\{[^}]*articles[^}]*\\}\\s*\\)", "validator_file": "views.py", "hints": ["Django's render shortcut combines a request, template, and context.", "The template needs the queryset under the variable name articles.", "Pass a context dictionary whose articles value is the queryset, then return the render result."]}
			],
			"expected_answers": {
				"views.py": [
					"from django.shortcuts import render\nfrom .models import Article\n\ndef article_list(request):\n    articles = Article.objects.all()\n    return render(request, 'articles.html', {'articles': articles})",
				],
			},
			"validation_mode": "server_ast",
			"solution_files": {
				"models.py": "from django.db import models\n\nclass Article(models.Model):\n    title = models.CharField(max_length=200)\n    body = models.TextField()\n",
				"views.py": "from django.shortcuts import render\nfrom .models import Article\n\ndef article_list(request):\n    articles = Article.objects.all()\n    return render(request, 'articles.html', {'articles': articles})",
			},
			"correct_output": "✅ Model wired to view!",
			"error_output": "❌ Incorrect. Review how views import models and query data.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH8: Permission decorator debug (Prof Auth) ──
		{
			"id": "thesis_p3_ch8",
			"title": "Fix Permission Decorator",
			"type": "free_type", "topic": "python",
			"file_name": "views.py",
			"code_lines": [
				"from django.contrib.auth.decorators import login_required",
				"from django.shortcuts import render",
				"",
				"# BUG: This view should require login but the decorator is missing",
				"def dashboard(request):",
				"    return render(request, 'dashboard.html')",
			],
			"mission_steps": [
				"In [b]views.py[/b], protect [b]dashboard[/b] so only authenticated users can reach it.",
				"Attach the protection directly to the existing [b]dashboard[/b] view function.",
			],
			"interactive_steps": [{"title": "Require an authenticated user", "description": "Apply Django's authentication decorator directly to [b]dashboard[/b].", "trigger": "code_contains", "validator_value": "@login_required\\s+def\\s+dashboard\\s*\\(", "hints": ["Django provides a decorator for views that require a signed-in user.", "The required decorator is already imported in this file.", "Place the imported decorator immediately above the dashboard function."]}],
			"placeholder": "Type the decorator...",
			"expected_answers": [
				"@login_required",
			],
			"validation_mode": "server_ast",
			"solution_code": "from django.contrib.auth.decorators import login_required\nfrom django.shortcuts import render\n\n@login_required\ndef dashboard(request):\n    return render(request, 'dashboard.html')",
			"correct_output": "✅ View is now protected!",
			"error_output": "❌ Incorrect. Review the decorator for protecting views.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH9: Multi-tab: views.py + urls.py + serializers.py (Prof REST) ──
		{
			"id": "thesis_p3_ch9",
			"title": "Fix REST Endpoint",
			"type": "free_type", "topic": "python",
			"files": {
				"serializers.py": "from rest_framework import serializers\nfrom .models import Post\n\nclass PostSerializer(serializers.ModelSerializer):\n    class Meta:\n        model = Post\n        fields = '__all__'\n",
				"views.py": "from rest_framework.decorators import api_view\nfrom rest_framework.response import Response\n# BUG: Missing serializer import and incomplete view\n\n@api_view(['GET'])\ndef post_list(request):\n    pass\n",
				"urls.py": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    path('api/posts/', views.post_list),\n]\n",
			},
			"mission_steps": [
				"In [b]views.py[/b], import the [b]Post[/b] model and its serializer from the current app.",
				"Inside [b]post_list[/b], retrieve the posts and serialize the collection with [b]many=True[/b].",
				"Return the serialized data through a DRF [b]Response[/b].",
			],
			"interactive_steps": [
				{"title": "Import the serializer", "description": "Add the [b]PostSerializer[/b] import to [b]views.py[/b].", "trigger": "code_contains", "validator_value": "from\\s+\\.serializers\\s+import\\s+PostSerializer", "validator_file": "views.py", "hints": ["The serializer is defined in the app's serializers module.", "Views must import the class they use.", "Add a relative import for PostSerializer from `.serializers`."]},
				{"title": "Import the model", "description": "Add the [b]Post[/b] model import to [b]views.py[/b].", "trigger": "code_contains", "validator_value": "from\\s+\\.models\\s+import\\s+Post", "validator_file": "views.py", "hints": ["The endpoint needs the model to retrieve records.", "The model is defined in the current app's models module.", "Import Post from `.models` in views.py."]},
				{"title": "Retrieve posts", "description": "Create a queryset containing the posts for the [b]GET /api/posts/[/b] list endpoint.", "trigger": "code_contains", "validator_value": "posts\\s*=\\s*Post\\.objects\\.all\\s*\\(\\s*\\)", "validator_file": "views.py", "hints": ["The endpoint returns a collection rather than one object.", "Use the model manager to retrieve the full collection.", "Assign the result of Post's all-records manager method to posts."]},
				{"title": "Serialize the collection", "description": "Create a [b]PostSerializer[/b] for the queryset in collection mode ([b]many=True[/b]).", "trigger": "code_contains", "validator_value": "serializer\\s*=\\s*PostSerializer\\s*\\(\\s*posts\\s*,\\s*many\\s*=\\s*True\\s*\\)", "validator_file": "views.py", "hints": ["A serializer converts model objects into response-ready data.", "This endpoint has multiple objects, so the serializer must know it received a collection.", "Pass the queryset to PostSerializer and enable its many-object option."]},
				{"title": "Return serialized data", "description": "Return the serializer's data through a DRF [b]Response[/b].", "trigger": "code_contains", "validator_value": "return\\s+Response\\s*\\(\\s*serializer\\.data\\s*\\)", "validator_file": "views.py", "hints": ["DRF's Response object carries API output.", "Use the serializer's converted data, not the serializer instance itself.", "Return a Response constructed from `serializer.data`."]}
			],
			"expected_answers": {
				"views.py": [
					"from rest_framework.decorators import api_view\nfrom rest_framework.response import Response\nfrom .serializers import PostSerializer\nfrom .models import Post\n\n@api_view(['GET'])\ndef post_list(request):\n    posts = Post.objects.all()\n    serializer = PostSerializer(posts, many=True)\n    return Response(serializer.data)",
				],
			},
			"validation_mode": "server_ast",
			"solution_files": {
				"serializers.py": "from rest_framework import serializers\nfrom .models import Post\n\nclass PostSerializer(serializers.ModelSerializer):\n    class Meta:\n        model = Post\n        fields = '__all__'\n",
				"views.py": "from rest_framework.decorators import api_view\nfrom rest_framework.response import Response\nfrom .serializers import PostSerializer\nfrom .models import Post\n\n@api_view(['GET'])\ndef post_list(request):\n    posts = Post.objects.all()\n    serializer = PostSerializer(posts, many=True)\n    return Response(serializer.data)",
				"urls.py": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    path('api/posts/', views.post_list),\n]",
			},
			"correct_output": "✅ REST API endpoint working!",
			"error_output": "❌ Incorrect. Review the DRF pattern for serializing querysets.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
		# ── CH10: Token auth flow debug (Prof Token) ──
		{
			"id": "thesis_p3_ch10",
			"title": "Token Authentication Setup",
			"type": "free_type", "topic": "python",
			"file_name": "settings.py",
			"code_lines": [
				"REST_FRAMEWORK = {",
				"    'DEFAULT_AUTHENTICATION_CLASSES': [",
				"        # BUG: Token authentication class is missing",
				"    ]",
				"}",
			],
			"mission_steps": [
				"In [b]settings.py[/b], add the DRF token authentication class to the configured authentication list.",
				"Keep the class path as a [b]string entry[/b] in the existing nested settings structure.",
			],
			"interactive_steps": [{"title": "Configure token authentication", "description": "Add the DRF [b]token authentication backend[/b] to the authentication class list in [b]settings.py[/b].", "trigger": "code_contains", "validator_value": "['\"]rest_framework\\.authentication\\.TokenAuthentication['\"]", "hints": ["REST framework reads authentication backends from DEFAULT_AUTHENTICATION_CLASSES.", "The setting expects import paths as strings in a list.", "Use the token authentication class provided by rest_framework.authentication."]}],
			"placeholder": "Type the class path...",
			"expected_answers": [
				"'rest_framework.authentication.TokenAuthentication',",
				"\"rest_framework.authentication.TokenAuthentication\",",
				"'rest_framework.authentication.TokenAuthentication'",
				"\"rest_framework.authentication.TokenAuthentication\"",
			],
			"validation_mode": "server_ast",
			"solution_code": "REST_FRAMEWORK = {\n    'DEFAULT_AUTHENTICATION_CLASSES': [\n        'rest_framework.authentication.TokenAuthentication',\n    ]\n}",
			"correct_output": "✅ Token Authentication configured!",
			"error_output": "❌ Incorrect. Review DRF authentication class paths.",
			"show_output": true,
			"output_type": "terminal",
			"timed": false,
		},
	]
