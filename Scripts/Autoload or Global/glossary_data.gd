# glossary_data.gd — Global autoload holding all Django / web dev glossary terms
# Add this to Project Settings → Autoloads as "GlossaryData"
extends Node

# Each entry: { "def": "definition text", "src": "source URL" }
const TERMS: Dictionary = {
	# ── Python ──────────────────────────────────────────────────────────────
	"python": { "def": "A high-level, interpreted programming language known for readable syntax and versatile web and script applications.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/" },
	"variable": { "def": "A named memory location that holds a data value that can be read or modified during execution.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/introduction.html" },
	"function": { "def": "A named block of code defined with `def` that executes when called and can accept arguments and return values.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/controlflow.html#defining-functions" },
	"loop": { "def": "A control flow statement (`for` or `while`) used to execute a block of code repeatedly.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/controlflow.html" },
	"list": { "def": "An ordered, mutable sequence of items enclosed in square brackets `[]`.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/datastructures.html" },
	"dictionary": { "def": "An unordered, mutable collection of key-value pairs enclosed in curly braces `{}`.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/datastructures.html#dictionaries" },
	"class": { "def": "A user-defined prototype or blueprint from which individual objects are instantiated.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/classes.html" },
	"import": { "def": "A keyword used to include functions, classes, or modules from external files or libraries.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/reference/import.html" },

	# ── Django Core ──────────────────────────────────────────────────────────
	"django": { "def": "A high-level Python web framework enforcing rapid development and clean Model-View-Template architecture.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/" },
	"framework": { "def": "A reusable software suite providing foundational architecture to build applications.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://developer.mozilla.org/en-US/docs/Learn/Server-side/First_steps/Web_frameworks" },
	"mvt": { "def": "Model-View-Template, Django's architecture separating database tables (Model), logic (View), and HTML (Template).", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/" },
	"model": { "def": "A Python class subclassing `models.Model` mapping directly to a relational database table schema.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/db/models/" },
	"view": { "def": "A callable function or class processing web requests and returning appropriate HTTP responses.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/http/views/" },
	"template": { "def": "An HTML file containing text placeholders and DTL logic tags rendered to produce final web pages.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"url": { "def": "A path pattern parsed by Django's URL dispatcher to route requests to designated views.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/http/urls/" },
	"orm": { "def": "Object-Relational Mapper, Django's database engine allowing database operations using pure Python code.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/db/queries/" },
	"migration": { "def": "Python code files recording model changes and translating them into database DDL operations.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/migrations/" },
	"admin": { "def": "Django's built-in, auto-generated web interface for record administration.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/ref/contrib/admin/" },
	"manage.py": { "def": "A project wrapper script used to execute local administrative commands like `runserver` or `migrate`.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/ref/django-admin/" },
	"settings.py": { "def": "The central project configuration file defining database links, middleware, installed apps, and static paths.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/topics/settings/" },
	"wsgi": { "def": "Web Server Gateway Interface, the standard entry point for deploying synchronous Django applications.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/howto/deployment/wsgi/" },
	"asgi": { "def": "Asynchronous Server Gateway Interface, the entry point for asynchronous Django deployments.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/howto/deployment/asgi/" },

	# ── Template Language ────────────────────────────────────────────────────
	"block": { "def": "A DTL tag (`{% block %}`) defining overrideable content sections in layout inheritance.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"extends": { "def": "A DTL tag (`{% extends %}`) specifying that the template inherits structure from a parent base template.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"include": { "def": "A DTL tag (`{% include %}`) used to embed one template snippet directly inside another.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"static": { "def": "A DTL tag (`{% static %}`) resolving relative file paths for CSS, JS, and image assets.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/howto/static-files/" },
	"context": { "def": "A key-value dictionary mapping Python variables to access names inside templates.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"template filter": { "def": "A transformation operator applied to template variables using the pipe character `|`.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/" },

	# ── Generic Views ────────────────────────────────────────────────────────
	"listview": { "def": "A built-in generic Class-Based View for rendering a list collection of model instances.", "src": "Django 6.1 Docs (Ch. 3.6 CBVs, pp. 415-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/" },
	"detailview": { "def": "A built-in generic Class-Based View for fetching and displaying a single model object record.", "src": "Django 6.1 Docs (Ch. 3.6 CBVs, pp. 415-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/" },
	"createview": { "def": "An editing Class-Based View rendering a model form to handle creation and insertion of a record.", "src": "Django 6.1 Docs (Ch. 3.6 CBVs, pp. 415-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/" },
	"updateview": { "def": "An editing Class-Based View populating a form to edit and update existing model fields.", "src": "Django 6.1 Docs (Ch. 3.6 CBVs, pp. 415-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/" },
	"deleteview": { "def": "An editing Class-Based View displaying a deletion prompt and confirming record removal.", "src": "Django 6.1 Docs (Ch. 3.6 CBVs, pp. 415-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/" },

	# ── Web Basics ───────────────────────────────────────────────────────────
	"html": { "def": "HyperText Markup Language, the standard tag-based language used to define web page structure.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/HTML" },
	"css": { "def": "Cascading Style Sheets, used to format presentation, typography, colors, and layouts of web documents.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/CSS" },
	"javascript": { "def": "A client-side scripting language used to create interactive and dynamic content within web browsers.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/JavaScript" },
	"http": { "def": "HyperText Transfer Protocol, the core protocol for fetching resources and transmitting web requests and responses.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/HTTP" },
	"get": { "def": "An HTTP request method used exclusively to retrieve data from a server without altering state.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Methods/GET" },
	"post": { "def": "An HTTP request method used to transmit payload data in the request body to create or update server resources.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Methods/POST" },
	"api": { "def": "Application Programming Interface, a set of defined contract endpoints allowing software applications to communicate.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Learn/JavaScript/Client-side_web_APIs/Introduction" },
	"rest": { "def": "Representational State Transfer, an architectural style for Web APIs relying on stateless operations and standard HTTP verbs.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Glossary/REST" },
	"json": { "def": "JavaScript Object Notation, a light textual data format widely used for structuring data payloads.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Learn/JavaScript/Objects/JSON" },
	"crud": { "def": "An acronym representing the four basic persistence operations: Create, Read, Update, and Delete.", "src": "Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Glossary/CRUD" },

	# ── Databases ────────────────────────────────────────────────────────────
	"database": { "def": "A structured electronic repository designed to store, query, and maintain data state.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/databases/" },
	"sql": { "def": "Structured Query Language, the standardized domain language used to query relational databases.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://developer.mozilla.org/en-US/docs/Glossary/SQL" },
	"sqlite": { "def": "A lightweight, serverless file-based database configured by default in Django.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/databases/" },
	"postgresql": { "def": "An enterprise-grade open-source relational database system widely paired with production Django applications.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/databases/" },
	"primary key": { "def": "A unique table column (usually `id` or `pk`) identifying each distinct record row.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/topics/db/models/" },
	"foreign key": { "def": "A relational model field (`ForeignKey`) establishing a many-to-one link to another model table.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/models/fields/#foreignkey" },

	# ── Virtual Environments ─────────────────────────────────────────────────
	"venv": { "def": "A tool providing isolated Python environment trees to separate dependencies per project.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.python.org/3/library/venv.html" },
	"pip": { "def": "The standard package manager used to search, install, and update third-party Python libraries.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://pip.pypa.io/en/stable/" },

	# ── Authentication (Prof Auth) ───────────────────────────────────────────
	"authentication": { "def": "The security process verifying user credentials and establishing proof of identity.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/" },
	"authenticate": { "def": "A function verifying credentials against configured user backends and returning a matching user object.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/default/" },
	"login": { "def": "The view helper function attaching an authenticated user ID to the current HTTP request session.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/default/" },
	"logout": { "def": "The view helper function clearing active session data and logging out the current user.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/default/" },
	"permission": { "def": "Granular authorization flags determining whether a user can create, view, edit, or delete a model record.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/default/" },
	"abstractuser": { "def": "A base class subclassed to create fully customizable user models while retaining default auth fields.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/customizing/" },
	"password hashing": { "def": "Storing secure cryptographic hashes (PBKDF2/SHA256) instead of readable plain text passwords.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/passwords/" },
	"decorator": { "def": "A Python function wrapper applied using `@` notation to modify or enforce rules on view execution.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.python.org/3/glossary.html#term-decorator" },
	"login_required": { "def": "A view decorator blocking unauthenticated users and redirecting them to the login path.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/auth/default/" },
	"middleware": { "def": "A light processing framework running hooks globally before and after view execution.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/http/middleware/" },
	"session": { "def": "A mechanism maintaining stateful data across multiple HTTP requests using persistent session cookies.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/topics/http/sessions/" },
	"superuser": { "def": "A specialized user account assigned all permissions and full administrative rights.", "src": "Django 6.1 Docs (Ch. 3.10 Auth, pp. 539-595) | https://docs.djangoproject.com/en/6.1/ref/django-admin/#createsuperuser" },

	# ── Python Syntax (Prof Syntax) ──────────────────────────────────────────
	"__init__": { "def": "The default constructor method in Python classes, run automatically when creating a new object instance.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/reference/datamodel.html#object.__init__" },
	"self": { "def": "The explicit reference parameter pointing to the instance of the class calling a method.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/classes.html" },
	"conditional": { "def": "Control structures (`if`, `elif`, `else`) that execute code blocks based on boolean condition evaluations.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/controlflow.html#if-statements" },
	"inheritance": { "def": "An OOP mechanism enabling a child class to derive attributes and methods from a parent class.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/classes.html#inheritance" },
	"constructor": { "def": "A special initialization method (`__init__`) used to set up initial attribute values when an object is created.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/reference/datamodel.html#object.__init__" },
	"object": { "def": "A concrete instance of a class containing real data values for defined properties.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/classes.html" },
	"exception": { "def": "An event or error raised during runtime that interrupts the normal execution flow.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/errors.html" },
	"try/except": { "def": "A block structure used to intercept and handle exceptions gracefully without crashing the application.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/tutorial/errors.html#handling-exceptions" },
	"requests": { "def": "A standard third-party HTTP library used in Python to send web requests to external servers.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python-requests.org/en/latest/" },
	"parameter": { "def": "A variable listed inside a function definition's parentheses to accept input values.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/glossary.html#term-parameter" },
	"return": { "def": "A statement that exits a function and passes an output value back to the caller.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/reference/simple_stmts.html#the-return-statement" },
	"boolean": { "def": "A primitive data type evaluating strictly to `True` or `False`.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/library/stdtypes.html#boolean-type-bool" },
	"string": { "def": "An immutable sequence of text characters enclosed in quotes.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/library/stdtypes.html#text-sequence-type-str" },
	"integer": { "def": "A numeric data type representing positive or negative whole numbers without decimal points.", "src": "Python Module 1 (Lessons 1-6, pp. 11-39) | https://docs.python.org/3/library/stdtypes.html#numeric-types-int-float-complex" },

	# ── Forms & CSRF (Prof Token) ────────────────────────────────────────────
	"form": { "def": "An HTML or Django class component used to collect, format, and validate client inputs.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/topics/forms/" },
	"modelform": { "def": "A subclassed form class that automatically generates form fields and validation rules directly from a Model schema.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/topics/forms/modelforms/" },
	"csrf": { "def": "Cross-Site Request Forgery, an exploit vector attempting unauthorized state-changing actions from authenticated users.", "src": "Django 6.1 Docs (Ch. 3.19 Security, pp. 744-746) | https://docs.djangoproject.com/en/6.1/ref/csrf/" },
	"csrf_token": { "def": "A secret, unpredictable cryptographic string validated on POST form submissions to prevent CSRF exploits.", "src": "Django 6.1 Docs (Ch. 3.19 Security, pp. 744-746) | https://docs.djangoproject.com/en/6.1/ref/csrf/" },
	"validation": { "def": "The verification process ensuring submitted inputs match required types, ranges, and security standards.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/ref/forms/validation/" },
	"widget": { "def": "Django's HTML rendering representation controlling how specific form input elements appear.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/ref/forms/widgets/" },
	"charfield": { "def": "A field class for models or forms that accepts short-to-medium length single-line text input.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/ref/models/fields/#charfield" },
	"cleaned_data": { "def": "A validated input dictionary available on a form after `is_valid()` executes successfully.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/ref/forms/api/" },
	"messages": { "def": "Django's notification framework (`django.contrib.messages`) used to render flash alerts for users.", "src": "Django 6.1 Docs (Ch. 3.4 Forms, pp. 355-370) | https://docs.djangoproject.com/en/6.1/ref/contrib/messages/" },

	# ── REST API & DRF (Prof REST) ───────────────────────────────────────────
	"serializer": { "def": "A DRF component converting model instances and QuerySets to native Python structures suitable for JSON rendering.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/serializers/" },
	"modelserializer": { "def": "A specialized DRF serializer class automatically deriving serializer fields directly from Django Models.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/serializers/#modelserializer" },
	"drf": { "def": "Django REST Framework, a powerful toolkit for designing customizable RESTful Web APIs.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/" },
	"viewset": { "def": "A DRF class combining full CRUD controller endpoint behaviors without explicit function routing.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/viewsets/" },
	"router": { "def": "A DRF class auto-generating canonical RESTful URL patterns for registered ViewSets.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/routers/" },
	"endpoint": { "def": "A specific Web API URL location allowing client applications to perform operations.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/tutorial/quickstart/" },
	"token": { "def": "An authentication key passed via request headers (`Authorization: Token <key>`) to prove API identity.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/authentication/#tokenauthentication" },
	"status code": { "def": "A number returned by a server to indicate what happened. 200 = OK, 404 = Not Found, 500 = Server Error.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Status" },
	"pagination": { "def": "Splitting a large set of results into smaller pages. Example: showing 10 posts per page instead of all 1,000.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/pagination/" },
	"throttling": { "def": "Limiting how many API requests a user can make in a given time period to prevent abuse.", "src": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/throttling/" },

	# ── Views & Project Setup (Prof View) ────────────────────────────────────
	"startproject": { "def": "A `django-admin` command that generates the directory scaffold for a new Django project.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/ref/django-admin/#startproject" },
	"startapp": { "def": "A `manage.py` command that generates a module scaffold for a new Django application.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/ref/django-admin/#startapp" },
	"installed_apps": { "def": "A configuration list in `settings.py` designating all active apps enabled in the project.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/ref/settings/#installed-apps" },
	"render": { "def": "A shortcut function pairing context dictionaries with template files to return an `HttpResponse`.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#render" },
	"apps.py": { "def": "The application metadata file containing the `AppConfig` class definition for app initialization.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/ref/applications/" },
	"urls.py": { "def": "The URL routing file containing pattern definitions (`urlpatterns`) matching paths to view callables.", "src": "Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/topics/http/urls/" },
	"slug": { "def": "A short URL-friendly text string consisting only of letters, numbers, hyphens, or underscores.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/ref/models/fields/#slugfield" },
	"redirect": { "def": "A shortcut function returning an HTTP redirect response sending users to a target URL.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#redirect" },
	"httpresponse": { "def": "Django's HTTP response object carrying rendered body strings back to client web browsers.", "src": "Django 6.1 Docs (Ch. 2.3-2.5, pp. 20-52) | https://docs.djangoproject.com/en/6.1/ref/request-response/" },
	"queryset": { "def": "A lazy-evaluated collection of database object records retrieved through the ORM.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/" },
	"mixin": { "def": "A class providing modular functionality intended to be inherited alongside generic Class-Based Views.", "src": "Django 6.1 Docs (Ch. 3.6 CBVs, pp. 415-440) | https://docs.djangoproject.com/en/6.1/ref/class-based-views/mixins/" },

	# ── Templates & Markup (Prof Markup) ─────────────────────────────────────
	"base template": { "def": "A top-level master HTML template containing global structural elements like headers and navigation.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"template tag": { "def": "DTL logic markers enclosed in `{% %}` performing control flow, loops, or asset loading.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/" },
	"template variable": { "def": "Expression markers enclosed in `{{ }}` evaluated to output text into rendered HTML.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/" },
	"csrf_token tag": { "def": "A security tag (`{% csrf_token %}`) outputting hidden tokens inside forms to stop CSRF attacks.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/#csrf-token" },
	"load tag": { "def": "A template tag (`{% load %}`) importing custom tags or static asset managers into template scope.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/#load" },
	"for tag": { "def": "A DTL loop tag (`{% for %}`) iterating over lists or QuerySets within templates.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/#for" },
	"if tag": { "def": "A DTL logic tag (`{% if %}`) rendering template regions conditionally based on boolean evaluations.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/#if" },
	"url tag": { "def": "A DTL tag (`{% url %}`) generating absolute paths dynamically from named URL patterns.", "src": "Django 6.1 Docs (Ch. 3.5 DTL, pp. 380-395) | https://docs.djangoproject.com/en/6.1/ref/templates/builtins/#url" },

	# ── Database & Queries (Prof Query) ──────────────────────────────────────
	"queryset api": { "def": "The complete ORM method library (`all()`, `filter()`, `exclude()`) used to manage database queries.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/" },
	"filter()": { "def": "A QuerySet method returning a refined set of records matching provided parameter lookups.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#filter" },
	"exclude": { "def": "A QuerySet method returning a refined set of records omitting matches to provided parameters.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#exclude" },
	"aggregate": { "def": "An ORM method calculating summary calculations (like averages or sums) over an entire QuerySet.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/topics/db/aggregation/" },
	"annotate": { "def": "An ORM method attaching calculated per-item fields across each record in a QuerySet.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#annotate" },
	"many-to-many": { "def": "A relational field (`ManyToManyField`) connecting multiple records in one table to multiple in another.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/topics/db/examples/many_to_many/" },
	"one-to-many": { "def": "A database relationship where a single parent row links to multiple child rows via a `ForeignKey`.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/topics/db/examples/many_to_one/" },
	"manager": { "def": "The primary database query interface (`Model.objects`) through which ORM queries are executed.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/topics/db/managers/" },
	"lookup": { "def": "Double-underscore field modifiers (e.g., `__icontains`, `__gte`) used inside query filters.", "src": "Django 6.1 Docs (Ch. 3.2, pp. 107-160) | https://docs.djangoproject.com/en/6.1/topics/db/queries/#field-lookups" },
}

func get_definition(term: String) -> String:
	var key = term.to_lower().strip_edges()
	var entry = TERMS.get(key, null)
	if entry is Dictionary:
		return entry.get("def", "No definition found for '%s'." % term)
	return "No definition found for '%s'." % term

func get_source(term: String) -> String:
	var key = term.to_lower().strip_edges()
	var entry = TERMS.get(key, null)
	if entry is Dictionary:
		return entry.get("src", "")
	return ""

func has_term(term: String) -> bool:
	return TERMS.has(term.to_lower().strip_edges())

# ── Auto-link: wrap glossary terms in clickable [url] BBCode ─────────────────
# Handles BOTH plain text matches AND [b]bold[/b] terms on slides.
# Multiple terms per bullet are supported.
func auto_link(text: String) -> String:
	# Sort terms longer-first so "generic views" matches before "views"
	var term_list = TERMS.keys()
	term_list.sort_custom(func(a, b): return a.length() > b.length())

	for term in term_list:
		# Skip very short terms (3 chars or fewer) to avoid over-matching
		if term.length() < 4:
			continue

		# ── Pass 1: Replace [b]Term[/b] → [url=term][b][color=#e0c675]Term[/color][/b][/url]
		# This catches the bold keywords professors use on slides
		var lower_text = text.to_lower()
		var bold_open = "[b]"
		var bold_close = "[/b]"
		var search_start = 0
		while true:
			var bo = lower_text.find(bold_open, search_start)
			if bo < 0:
				break
			var bc = lower_text.find(bold_close, bo + bold_open.length())
			if bc < 0:
				break
			var inner_start = bo + bold_open.length()
			var inner = text.substr(inner_start, bc - inner_start)
			if inner.to_lower().strip_edges() == term:
				# Check not already wrapped in [url]
				var before_chunk = text.substr(0, bo)
				if before_chunk.ends_with("[url=" + term + "]") or "[url=" in text.substr(maxi(0, bo - 40), 40):
					search_start = bc + bold_close.length()
					lower_text = text.to_lower()
					continue
				var replacement = "[url=" + term + "][b][color=#e0c675]" + inner + "[/color][/b][/url]"
				text = text.substr(0, bo) + replacement + text.substr(bc + bold_close.length())
				lower_text = text.to_lower()
				search_start = bo + replacement.length()
				continue
			search_start = bc + bold_close.length()

		# ── Pass 2: Plain text matches (not inside any BBCode tag)
		lower_text = text.to_lower()
		var idx = lower_text.find(term)
		if idx >= 0:
			var before = text.substr(0, idx)
			# Skip if already inside a tag or already [url]-linked
			var open_brackets = before.count("[") - before.count("]")
			if open_brackets <= 0 and not "[url=" + term + "]" in before.substr(maxi(0, before.length() - 60)):
				var original = text.substr(idx, term.length())
				var link = "[url=%s][color=#e0c675]%s[/color][/url]" % [term, original]
				text = text.substr(0, idx) + link + text.substr(idx + term.length())

	return text
