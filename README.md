# Campus Voice

A small site where students at Lahore universities can report campus problems, follow a public status tracker with a 7 day response clock, and answer a short before and after survey. Built for the Civics and Community Engagement project (SDG 16, Target 16.7).

It is plain HTML, CSS and JavaScript with a Supabase database. There is no build step.

## Files

- `index.html` - the whole site
- `config.js` - your Supabase URL and anon key
- `schema.sql` - database tables and access rules
- `vercel.json` - basic security headers

## Setup

### 1. Create the database

1. Make a free project at supabase.com.
2. Open SQL Editor, paste all of `schema.sql`, and run it.

### 2. Create the three moderator accounts

1. In Supabase go to Authentication > Users > Add user > Create new user. Do this for each of the three group members. Tick "Auto confirm user".
2. Go to Authentication > Sign In / Providers and turn off "Allow new users to sign up". This stops strangers creating accounts.
3. In the SQL Editor run this with your three real emails:

```sql
insert into public.moderators (user_id)
select id from auth.users
where email in ('one@example.com', 'two@example.com', 'three@example.com');
```

Only accounts listed in `moderators` can change statuses, hide reports or see the moderator desk.

### 3. Add your keys

Open Project Settings > API. Copy the Project URL and the anon public key into `config.js`. The anon key is meant to be public. The rules in `schema.sql` are what protect the data. Never put the service role key anywhere in this project.

### 4. Deploy on Vercel

1. Put these files in a GitHub repository.
2. In Vercel choose Add New > Project and import the repository.
3. Framework preset: Other. Leave the build command and output folder empty.
4. Deploy. Open the link.

### 5. Check it works

1. Open the site and file a test report. It should appear on the Tracker.
2. Open Moderator sign in (link in the footer) and sign in with a moderator account.
3. Change the report status on the Tracker and check the response clock updates.
4. In the Moderator desk, open Survey results and set the phase to Baseline.

## Notes

- Reports and survey answers are anonymous. No names or accounts are stored for students.
- Anyone with the link can file reports, so moderators need to hide spam or reports that name a person. There is a hidden field and a short wait between reports, but no strong spam protection. If spam becomes a problem, add Cloudflare Turnstile.
- The Moderator desk has a "Load sample entries" button for demos. Sample entries are labelled and should be removed before the real pilot.
- Export reports and survey answers as CSV from the Moderator desk for the final report.
