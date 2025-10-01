# OpenEMR Screener Quiz

NOTE: Please do not use this repository for development or deployment of OpenEMR. This was created to answer the questions related to a screener quiz for a Junior Developer role.

## Virtual Host Setup

As I don't have access to a VPS to set up OpenEMR remotely, I have instead dockerized the environment. While there is an official Docker container for OpenEMR, I have re-created it from scratch, with a stock PHP and MariaDB container, to show my abilities to properly deploy a LAMP site.

To setup the master branch and stable branch sites, simply run `./setup.sh` then run `docker compose up -d`

## Git and Source Control

#### Best practices for managing a project with Git
A list of random tips in no random order:
* Protect the master branch, and only allow additions through pull requests.
* Create new branches for adding in features.
* Use `rebase` instead of `merge` when updating a fork.
* Use tags to denote the source code for releases.
* You can use Git hooks, or Github actions, to automatically perform unit tests and deployments.

#### Why should you not have copies of a repository on a Staging or Production node
As staging and production nodes are public facing, it is open to the risk of being breached. By having a repository on a public node, a hacker gains access to not only the source code, but the entire history of the codebase. Depending on security standards, historical versions of files might include secrets, like API keys or passwords.

#### What is `git cherry-pick`, and how could it be helpful?
Git's `cherry-pick` allows you to apply a singular commit from one branch into another branch. An example of how this could be useful can be seen when you have a codebase with different major releases, with older releases still being maintained. Imagine a CVE comes out for your program, and it affects multiple releases. By patching the CVE on the latest release, maintainers of older releases can `cherry-pick` that patch to also fix their version.

#### How can `git reflog` help find a file's history
Git's `reflog` gives a breadcrumb trail of every action that has been done on a repository. While `git blame` gives the changes of a file's current status, and which commits modified the current file, reflog gives a more overarching history of that file.

## Xdebug Tasks

#### Why is `interface/globals.php` critical
The `globals` file is a set of static, default values that are commonly utilized in different scripts.

#### How does `interface/login/login.php` use `globals`?
When the login script first `require`s the globals script, it instantly includes all vendor dependencies, allowing it to then use Twig on the next action. Globals is also used in order to infer which layout/style to render the page in (`login_page_layout`).

## OpenEMR Schema

#### Explain the purpose and stored data of these tables
* `patient_data`
  * The information on a specific patient
  * Contains information like name, sex, home address, DOB, DOD, and a lot of other personal information
  * Looks like a very sensitive database table.

* `form_encounter`
  * This table seems to be a abstract definition of the event of a patient meeting with a doctor.
  * Has references pointing to a patient (`pid`), `provider_id`, and `reason` (Most likely what a patient inputs when filing an appointment?).
  * There is reference to encounter in other tables, like `prescriptions`, `payments`, and claims.
  * I am unsure if the `form_` prefix has any significance, might mean that this is the digital equivilant to an encounter form?

* `forms`
  * Looks like a more abstract class of the previous `form_encounter`, most likely used to link any `form_` prefixed entries to a patient.

* `users`
  * The information on a person who has access to the OpenEMR dashboard.
  * Includes a lot of personal information, like name, home address, and other info.
  * Looking up the documentaiton on the database schema claims that this is not for patients.

* `users_secure`
  * Contains login information, like the current password and previous passwords, the amount of login failures, and when the password was last updated.
  * This is most likely split from `users` as it contains encrypted text?
  * Can also be split for database administering abilities, allowing lower level employees to edit users without having access to their hashed passwds.

* `list_options`
  * A table that holds all of the site's available options for every `<option>` tag.
  * Giving an example from `form_encounter`, the `encounter-type` entry in it can contain one of the options:
    * visit-after-hours
    * weekend-visit
    * new-patient
    * etc.

* `layout_options`
  * The docs claim it "Holds the layout settings for a specific dynamic field in the system"
  * Grepping for `layout_options` shows a lot of HTML code, making me believe this might be a way of programically styling inputs with Twig?

#### Write a query to return: patient's first name, last name, PID, encounter number, and forms used in encounters within a specific date or range

I am unsure of what forms are being referenced here, as the `forms` table has no references to `form_encounter`. As such, I'm assuming it has to do with physical documents?

```sql
SELECT p.fname, p.lname, p.id, e.encounter, d.doc_type
    FROM patient_data AS p
    JOIN (form_encounter AS e, onsite_documents AS d)
    ON (p.id = e.pid AND e.encounter = d.encounter)
    WHERE e.date BETWEEN '2020-1-1' AND '2026-1-1';
```

#### Write a query to return: PID and encounter ids for a date range

```sql
SELECT pid, encounter FROM form_encounter WHERE date BETWEEN '2020-10-1' AND '2025-10-1';
```

#### Identify which table/column records when a form has been deleted

It seems that the `forms` table has a `deleted` flag, which is used to tell that the accomponying form no longer exists.

#### Identify the view in the OpenEMR interface that updates the `list_options` table

Grepping the interfaces directory has lead me to find the file `/interfaces/super/edit_list.php`, which has references to deleting and inserting into the `list_options` table.

#### Identify the view in the OpenEMR interface that updates the `layout_options` table

Using the same method as above, I have found the file `/interfaces/super/edit_layout.php`, that also has references to inserting, updating, and deleting from the `layout_options` table.

#### Make a change using the OpenEMR interface and demostrate the change in the raw data

I created a new patient, and encounter in the webapp. With that, I was able to query for the changes I made to the database.

```
MariaDB [open-emr]> SELECT e.encounter, e.pid, p.lname, e.reason, e.sensitivity FROM form_encounter AS e JOIN patient_data AS p ON p.id=e.pid;
+-----------+------+-------+--------+-------------+
| encounter | pid  | lname | reason | sensitivity |
+-----------+------+-------+--------+-------------+
|         2 |    1 | Wag   | Test   |             |
+-----------+------+-------+--------+-------------+

```

#### Explain how `layout_options` and `list_options` are related to creating or updating layout based forms

`layout_options` is the foundation for an input in a form, which can be set to any type of input (text, numerical, date, option), with `list_options` allowing you to set a given input to an `<option>` input with a fixed set of options to choose from.
