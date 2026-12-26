/* ============================================================
   Movie Ratings Analysis (MovieLens)
   03 - Analysis queries
   Run 01_create_database.sql then 02_load_data.sql first.
   ============================================================ */

/* Q1. How big is the dataset? */
SELECT COUNT(*) AS ratings,
       COUNT(DISTINCT user_id) AS users,
       COUNT(DISTINCT movie_id) AS movies_rated,
       (SELECT COUNT(*) FROM dbo.movies) AS movies_in_catalogue,
       CAST(AVG(rating * 1.0) AS DECIMAL(4,3)) AS average_rating,
       MIN(rated_date) AS first_rating,
       MAX(rated_date) AS last_rating
FROM dbo.ratings;

/* Q2. How are the half-star ratings distributed? */
SELECT rating,
       COUNT(*) AS ratings,
       CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS pct_of_ratings
FROM dbo.ratings
GROUP BY rating
ORDER BY rating;

/* Q3. Which genres get the best ratings, and how much evidence is behind each? */
SELECT g.genre,
       COUNT(*) AS ratings,
       COUNT(DISTINCT r.movie_id) AS movies,
       CAST(AVG(r.rating * 1.0) AS DECIMAL(4,2)) AS average_rating
FROM dbo.ratings r
JOIN dbo.movie_genres g ON g.movie_id = r.movie_id
GROUP BY g.genre
ORDER BY average_rating DESC;

/* Q4. Highest rated films with at least 100 ratings. */
WITH mv AS (
    SELECT movie_id, COUNT(*) AS rating_count, AVG(rating * 1.0) AS average_rating
    FROM dbo.ratings
    GROUP BY movie_id
), ranked AS (
    SELECT movie_id, rating_count, average_rating,
           ROW_NUMBER() OVER (ORDER BY average_rating DESC, rating_count DESC) AS rn
    FROM mv
    WHERE rating_count >= 100
)
SELECT r.rn, m.title, m.release_year, r.rating_count,
       CAST(r.average_rating AS DECIMAL(4,2)) AS average_rating
FROM ranked r
JOIN dbo.movies m ON m.movie_id = r.movie_id
WHERE r.rn <= 15
ORDER BY r.rn;

/* Q5. The same ranking, corrected for small samples.
       Bayesian weighted rating: a film with few ratings is pulled towards the
       catalogue average instead of being trusted at face value.
       weighted = (v / (v + m)) * R + (m / (v + m)) * C   with m = 50, C = catalogue mean */
WITH mv AS (
    SELECT movie_id, COUNT(*) AS v, AVG(rating * 1.0) AS r
    FROM dbo.ratings
    GROUP BY movie_id
), c AS (
    SELECT AVG(rating * 1.0) AS catalogue_mean FROM dbo.ratings
), scored AS (
    SELECT mv.movie_id, mv.v, mv.r,
           (mv.v * 1.0 / (mv.v + 50)) * mv.r + (50.0 / (mv.v + 50)) * c.catalogue_mean AS weighted_rating
    FROM mv CROSS JOIN c
    WHERE mv.v >= 50
), ranked AS (
    SELECT movie_id, v, r, weighted_rating,
           ROW_NUMBER() OVER (ORDER BY weighted_rating DESC) AS rn
    FROM scored
)
SELECT s.rn, m.title, m.release_year, s.v AS ratings,
       CAST(s.r AS DECIMAL(4,2)) AS average_rating,
       CAST(s.weighted_rating AS DECIMAL(4,3)) AS weighted_rating
FROM ranked s
JOIN dbo.movies m ON m.movie_id = s.movie_id
WHERE s.rn <= 15
ORDER BY s.rn;

/* Q6. Do popular films get better ratings, or is the opposite true? */
WITH mv AS (
    SELECT movie_id, COUNT(*) AS rating_count, AVG(rating * 1.0) AS average_rating
    FROM dbo.ratings
    GROUP BY movie_id
)
SELECT CASE WHEN rating_count < 5 THEN '1. under 5'
            WHEN rating_count < 20 THEN '2. 5-19'
            WHEN rating_count < 50 THEN '3. 20-49'
            WHEN rating_count < 100 THEN '4. 50-99'
            WHEN rating_count < 200 THEN '5. 100-199'
            ELSE '6. 200 or more' END AS ratings_per_movie,
       COUNT(*) AS movies,
       SUM(rating_count) AS ratings,
       CAST(AVG(average_rating) AS DECIMAL(4,2)) AS average_rating,
       CAST(MIN(average_rating) AS DECIMAL(4,2)) AS lowest_movie_average,
       CAST(MAX(average_rating) AS DECIMAL(4,2)) AS highest_movie_average
FROM mv
GROUP BY CASE WHEN rating_count < 5 THEN '1. under 5'
              WHEN rating_count < 20 THEN '2. 5-19'
              WHEN rating_count < 50 THEN '3. 20-49'
              WHEN rating_count < 100 THEN '4. 50-99'
              WHEN rating_count < 200 THEN '5. 100-199'
              ELSE '6. 200 or more' END
ORDER BY ratings_per_movie;

/* Q7. Which decades do users rate highest? */
SELECT CAST(m.release_year / 10 AS INT) * 10 AS decade,
       COUNT(*) AS ratings,
       COUNT(DISTINCT r.movie_id) AS movies,
       CAST(AVG(r.rating * 1.0) AS DECIMAL(4,2)) AS average_rating
FROM dbo.ratings r
JOIN dbo.movies m ON m.movie_id = r.movie_id
WHERE m.release_year IS NOT NULL
GROUP BY CAST(m.release_year / 10 AS INT) * 10
HAVING COUNT(*) >= 1000
ORDER BY decade;

/* Q8. Who rates: how much of the data comes from the heaviest users,
       and do they rate differently? */
WITH u AS (
    SELECT user_id, COUNT(*) AS ratings, AVG(rating * 1.0) AS average_rating
    FROM dbo.ratings
    GROUP BY user_id
), d AS (
    SELECT user_id, ratings, average_rating,
           NTILE(10) OVER (ORDER BY ratings) AS activity_decile
    FROM u
)
SELECT activity_decile,
       COUNT(*) AS users,
       SUM(ratings) AS ratings,
       CAST(SUM(ratings) * 100.0 / SUM(SUM(ratings)) OVER () AS DECIMAL(5,2)) AS pct_of_ratings,
       CAST(AVG(average_rating) AS DECIMAL(4,2)) AS avg_rating_given
FROM d
GROUP BY activity_decile
ORDER BY activity_decile;

/* Q9. Is attention concentrated on a few films? */
WITH mv AS (
    SELECT movie_id, COUNT(*) AS rating_count FROM dbo.ratings GROUP BY movie_id
), ranked AS (
    SELECT rating_count,
           ROW_NUMBER() OVER (ORDER BY rating_count DESC) AS rn,
           COUNT(*) OVER () AS total_movies
    FROM mv
)
SELECT CAST((rn * 10.0 + total_movies - 1) / total_movies AS INT) AS decile,
       COUNT(*) AS movies,
       SUM(rating_count) AS ratings,
       CAST(SUM(rating_count) * 100.0 / SUM(SUM(rating_count)) OVER () AS DECIMAL(5,2)) AS pct_of_ratings
FROM ranked
GROUP BY CAST((rn * 10.0 + total_movies - 1) / total_movies AS INT)
ORDER BY decile;

/* Q10. Which genre pairs appear together most often? */
WITH pairs AS (
    SELECT g1.genre AS genre_a, g2.genre AS genre_b, COUNT(DISTINCT g1.movie_id) AS movies
    FROM dbo.movie_genres g1
    JOIN dbo.movie_genres g2
      ON g1.movie_id = g2.movie_id AND g1.genre < g2.genre
    GROUP BY g1.genre, g2.genre
), ranked AS (
    SELECT genre_a, genre_b, movies, ROW_NUMBER() OVER (ORDER BY movies DESC) AS rn FROM pairs
)
SELECT rn, genre_a, genre_b, movies FROM ranked WHERE rn <= 12 ORDER BY rn;

/* Q11. How has rating activity moved over the years? */
SELECT rated_year,
       COUNT(*) AS ratings,
       COUNT(DISTINCT user_id) AS users,
       COUNT(DISTINCT movie_id) AS movies,
       CAST(AVG(rating * 1.0) AS DECIMAL(4,2)) AS average_rating
FROM dbo.ratings
GROUP BY rated_year
ORDER BY rated_year;

/* Q12. What do users tag films with most? */
WITH t AS (
    SELECT tag, COUNT(*) AS uses, COUNT(DISTINCT movie_id) AS movies
    FROM dbo.tags
    GROUP BY tag
), ranked AS (
    SELECT tag, uses, movies, ROW_NUMBER() OVER (ORDER BY uses DESC, tag) AS rn FROM t
)
SELECT rn, tag, uses, movies FROM ranked WHERE rn <= 15 ORDER BY rn;
