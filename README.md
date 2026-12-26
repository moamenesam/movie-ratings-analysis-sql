# Movie Ratings Analysis (SQL Server)

An analysis of **100,836 movie ratings** from 610 users, written in T-SQL and run in SQL Server. The question behind it: **does a high average rating actually mean a good film, or does it mean a film that few people bothered to rate?**

## Business question

A streaming catalogue team wants to build a "top films" list and understand its audience:

1. What does the rating distribution look like, and how much of it is 5 stars?
2. Which genres and which decades rate highest?
3. What is the best-rated film once small samples are corrected for?
4. Do popular films rate higher, or do only people who expect to like a film watch it?
5. Who produces the ratings, and do the heaviest users rate differently?

## Data

- **Source:** GroupLens, *MovieLens Latest Small* - <https://grouplens.org/datasets/movielens/latest/>
- **Files used:** the four original CSVs, copied into `data/` unchanged except for the derived columns listed below.
- **What it is:** 100,836 half-star ratings (0.5 to 5.0) applied by 610 users to 9,724 films, from 29 March 1996 to 24 September 2018, plus 3,683 free-text tags.

| File | Rows | Notes |
| --- | --- | --- |
| `movies.csv` | 9,742 | `release_year` added, parsed from the "(1995)" at the end of the title (13 titles have no year) |
| `movie_genres.csv` | 22,084 | the pipe-separated genre list split into one row per film and genre |
| `ratings.csv` | 100,836 | `rated_date` and `rated_year` added from the original unix timestamp |
| `tags.csv` | 3,683 | `tagged_date` added from the timestamp |

## How to run it

1. Open SQL Server Management Studio (or Azure Data Studio).
2. Run `sql/01_create_database.sql` - creates the `MovieLens` database and the four tables.
3. Run `sql/02_load_data.sql` - inserts every row. No file paths or bulk-load permissions needed.
4. Run `sql/03_analysis_queries.sql` - twelve queries, each labelled with its question.

Expected counts after step 3: movies `9742`, movie_genres `22084`, ratings `100836`, tags `3683`.

## What the analysis found

**1. The catalogue average is 3.502, and only 13% of ratings are five stars.**

| Rating | Ratings | Share |
| --- | --- | --- |
| 0.5 | 1,370 | 1.36% |
| 1.0 | 2,811 | 2.79% |
| 1.5 | 1,791 | 1.78% |
| 2.0 | 7,551 | 7.49% |
| 2.5 | 5,550 | 5.50% |
| 3.0 | 20,047 | 19.88% |
| 3.5 | 13,136 | 13.03% |
| 4.0 | 26,818 | **26.60%** |
| 4.5 | 8,551 | 8.48% |
| 5.0 | 13,211 | 13.10% |

4.0 is the modal rating; the scale leans generous, which makes the average a poor discriminator on its own.

**2. Genre averages are close together and partly an artefact of who rates that genre.** Film-Noir leads at 3.92, but on 870 ratings from 85 films. War (3.81 on 4,859) and Documentary (3.80 on 1,219) follow. At the bottom: Horror 3.26, Comedy 3.39, Children 3.41. Drama - the biggest genre by far at 41,928 ratings - sits at 3.66. The spread from best to worst genre is 0.66 of a star, smaller than the spread inside any single genre.

**3. The best-rated film with at least 100 ratings is The Shawshank Redemption at 4.43**, from 317 ratings. Behind it: The Godfather 4.29 (192), Fight Club 4.27 (218), The Godfather Part II 4.26 (129), The Departed 4.25 (107).

**4. Correcting for small samples changes the ranking.** The weighted rating pulls every film towards the 3.502 catalogue mean in proportion to how little evidence it has (`m = 50`):

| Rank | Film | Ratings | Average | Weighted |
| --- | --- | --- | --- | --- |
| 1 | Shawshank Redemption, The (1994) | 317 | 4.43 | 4.303 |
| 2 | Fight Club (1999) | 218 | 4.27 | 4.129 |
| 3 | Godfather, The (1972) | 192 | 4.29 | 4.126 |
| 4 | Star Wars: Episode IV (1977) | 251 | 4.23 | 4.110 |
| 5 | Pulp Fiction (1994) | 307 | 4.20 | 4.100 |

Pulp Fiction and The Matrix enter the top five; The Godfather Part II falls from 4th to 14th, and The Dark Knight from 8th to 13th. The raw ranking rewards films that a small group loved.

**5. Popular films are rated higher - which is a selection effect, not proof they are better.**

| Ratings per film | Films | Average of film averages | Lowest film | Highest film |
| --- | --- | --- | --- | --- |
| Under 5 | 6,074 | 3.21 | 0.5 | 5.0 |
| 5-19 | 2,353 | 3.25 | 0.8 | 4.9 |
| 20-49 | 847 | 3.45 | 1.93 | 4.48 |
| 50-99 | 312 | 3.59 | 2.21 | 4.27 |
| 100-199 | 119 | 3.78 | 2.91 | 4.29 |
| 200 or more | 19 | 4.08 | 3.45 | 4.43 |

The most-rated films have the tightest range. A film with four ratings can be anything from 0.5 to 5.0; a film with 200 ratings is never below 3.45.

**6. Older films rate better here.** The 1940s average 3.87 and the 1950s 3.85, against 3.43 for the 1990s - which supplies 37,087 of the ratings. This is a panel effect: the 610 users are film enthusiasts who chose to watch the classics.

**7. Attention is concentrated.** The top 10% of films receive 60.02% of all ratings. The bottom 30% receive 2.9% between them - most of the catalogue has almost no signal.

**8. The heaviest users dominate the data and rate lower.** The most active decile (61 users) produced 47.72% of all ratings, and their average rating is 3.36 against 3.60-3.82 for the lighter deciles. Any catalogue-wide average is mostly the opinion of a few dozen harsh raters.

**9. Genre pairs are predictable.** Comedy + Drama appears in 1,013 films, Drama + Romance in 934, Comedy + Romance in 884 - useful for building similarity features, not for judging quality.

**10. Tagging is thin and partly private workflow.** The most used tag is "In Netflix queue" (131 uses), which describes the user's to-do list rather than the film. The first real descriptors are "atmospheric" (36), "superhero" (24) and "thought-provoking" (24).

## Recommendations

1. **Never rank by raw average.** Use a weighted rating with a minimum vote count, or the top of the list will be films with three enthusiastic ratings.
2. **Set a threshold before publishing a top-N list.** At 100 ratings the list is stable; below 20 it is noise.
3. **Treat genre averages as description, not recommendation.** A 0.66-star spread across genres does not justify genre-based ranking.
4. **Weight for user activity.** Half the ratings come from 61 people; a product using this data should normalise per user or it will learn one panel's taste.
5. **Do not use tags as content metadata.** They are sparse and dominated by personal workflow labels.

## Limitations

- 610 users, all volunteers who chose to rate films. This is not a representative audience, and the ratings say more about the panel than about the general public.
- The catalogue is 9,742 films, but only 9,724 have any rating and 6,074 have fewer than five. Per-film statistics outside the popular head are unreliable.
- Ratings are not independent of availability: a user can only rate what they watched, which is the selection effect in finding 5.
- No demographic data, so no audience segmentation by age, country or device.
- The Bayesian prior (`m = 50`) is a choice, not a fitted parameter; a different `m` shifts the ranking slightly but not the top film.

## Files

```
movie-ratings-analysis-sql/
├── data/
│   ├── movies.csv           9,742 films with release_year added
│   ├── movie_genres.csv     22,084 film-genre rows
│   ├── ratings.csv          100,836 ratings with date and year added
│   └── tags.csv             3,683 tags
├── sql/
│   ├── 01_create_database.sql     database and four tables
│   ├── 02_load_data.sql           every row as INSERT statements
│   └── 03_analysis_queries.sql    the twelve analysis queries
└── README.md
```
