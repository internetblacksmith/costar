# frozen_string_literal: true

# Service for building timeline data from actor movies
class TimelineBuilder
  def initialize(actor1_movies, actor2_movies, actor1_name, actor2_name)
    @actor1_movies = actor1_movies
    @actor2_movies = actor2_movies
    @actor1_name = actor1_name
    @actor2_name = actor2_name
  end

  def build
    {
      years: sorted_years,
      shared_movies: shared_movies,
      processed_movies: processed_movies_by_year,
      shared_movies_by_year: shared_movies_by_year,
      year_scores: calculate_year_scores,
      year_winners: determine_year_winners,
      career_summary: calculate_career_summary
    }
  end

  private

  # Helper methods to support both DTOs and hashes
  def movie_id(movie)
    movie.respond_to?(:id) ? movie.id : movie[:id]
  end

  def movie_year(movie)
    movie.respond_to?(:year) ? movie.year : movie[:year]
  end

  def movie_title(movie)
    movie.respond_to?(:title) ? movie.title : movie[:title]
  end

  def movie_release_date(movie)
    movie.respond_to?(:release_date) ? movie.release_date : movie[:release_date]
  end

  def sorted_years
    all_years.uniq.compact.sort.reverse
  end

  def all_years
    (@actor1_movies + @actor2_movies).map { |m| movie_year(m) }
  end

  def shared_movies
    @shared_movies ||= find_shared_movies
  end

  def find_shared_movies
    actor1_movie_ids = @actor1_movies.map { |m| movie_id(m) }
    @actor2_movies.select { |movie| actor1_movie_ids.include?(movie_id(movie)) }
  end

  def processed_movies_by_year
    result = {}

    sorted_years.each do |year|
      result[year] = process_movies_for_year(year)
    end

    result
  end

  def shared_movies_by_year
    result = {}

    sorted_years.each do |year|
      result[year] = shared_movies.select { |m| movie_year(m) == year }
    end

    result
  end

  def process_movies_for_year(year)
    actor1_movies = @actor1_movies.select { |m| movie_year(m) == year }
    actor2_movies = @actor2_movies.select { |m| movie_year(m) == year }

    return [] if actor1_movies.empty? && actor2_movies.empty?

    all_movies_this_year = build_movie_list_for_year(actor1_movies, actor2_movies)
    all_movies_this_year.sort_by! { |item| movie_release_date(item[:movie]) || "0000-00-00" }

    group_shared_movies(all_movies_this_year)
  end

  def build_movie_list_for_year(actor1_movies, actor2_movies)
    all_movies = []

    # Add actor1 movies
    all_movies.concat(actor1_movies.map do |movie|
      create_movie_entry(movie, @actor1_name, :left)
    end)

    # Add actor2 movies
    all_movies.concat(actor2_movies.map do |movie|
      create_movie_entry(movie, @actor2_name, :right)
    end)

    all_movies
  end

  def create_movie_entry(movie, actor_name, side)
    {
      movie: movie,
      actor: actor_name,
      side: side,
      is_shared: shared_movies.any? { |shared| movie_id(shared) == movie_id(movie) }
    }
  end

  def group_shared_movies(movies)
    processed_movies = []
    shared_movie_ids = []

    movies.each do |item|
      if item[:is_shared] && !shared_movie_ids.include?(movie_id(item[:movie]))
        # Find both versions of this shared movie
        shared_versions = movies.select { |m| movie_id(m[:movie]) == movie_id(item[:movie]) }
        processed_movies << { type: :shared, movies: shared_versions }
        shared_movie_ids << movie_id(item[:movie])
      elsif !item[:is_shared]
        processed_movies << { type: :single, movie: item }
      end
    end

    processed_movies
  end

  # Calculate average scores for each actor per year
  def calculate_year_scores
    scores = {}

    sorted_years.each do |year|
      actor1_movies = @actor1_movies.select { |m| movie_year(m) == year }
      actor2_movies = @actor2_movies.select { |m| movie_year(m) == year }

      scores[year] = {
        actor1: calculate_average_score(actor1_movies),
        actor2: calculate_average_score(actor2_movies),
        actor1_count: actor1_movies.size,
        actor2_count: actor2_movies.size
      }
    end

    scores
  end

  # Determine who had better movies each year
  def determine_year_winners
    winners = {}
    year_scores = calculate_year_scores

    year_scores.each do |year, scores|
      next unless scores[:actor1][:average].positive? && scores[:actor2][:average].positive?

      winners[year] = if scores[:actor1][:average] > scores[:actor2][:average]
                        { winner: :actor1, margin: scores[:actor1][:average] - scores[:actor2][:average] }
                      elsif scores[:actor2][:average] > scores[:actor1][:average]
                        { winner: :actor2, margin: scores[:actor2][:average] - scores[:actor1][:average] }
                      else
                        { winner: :tie, margin: 0 }
                      end
    end

    winners
  end

  # Calculate average score for a set of movies
  def calculate_average_score(movies)
    rated_movies = movies.select { |m| movie_vote_average(m).positive? }

    if rated_movies.empty?
      { average: 0, count: 0 }
    else
      total_score = rated_movies.sum { |m| movie_vote_average(m) }
      { average: (total_score / rated_movies.size).round(2), count: rated_movies.size }
    end
  end

  # Helper to get vote average from movie (DTO or hash)
  def movie_vote_average(movie)
    if movie.respond_to?(:vote_average)
      movie.vote_average || 0.0
    else
      movie[:vote_average] || 0.0
    end
  end

  # Calculate overall career comparison
  def calculate_career_summary
    actor1_all_scores = calculate_average_score(@actor1_movies)
    actor2_all_scores = calculate_average_score(@actor2_movies)
    year_winners = determine_year_winners
    years_won = tally_year_winners(year_winners)
    overall_winner = determine_overall_winner(actor1_all_scores, actor2_all_scores)

    build_career_summary(actor1_all_scores, actor2_all_scores, year_winners, years_won, overall_winner)
  end

  def tally_year_winners(year_winners)
    tally = { actor1: 0, actor2: 0, ties: 0 }
    year_winners.each_value do |result|
      case result[:winner]
      when :actor1 then tally[:actor1] += 1
      when :actor2 then tally[:actor2] += 1
      when :tie then tally[:ties] += 1
      end
    end
    tally
  end

  def determine_overall_winner(actor1_scores, actor2_scores)
    if actor1_scores[:average] > actor2_scores[:average]
      :actor1
    elsif actor2_scores[:average] > actor1_scores[:average]
      :actor2
    else
      :tie
    end
  end

  def build_career_summary(actor1_scores, actor2_scores, year_winners, years_won, overall_winner)
    {
      actor1: actor_summary(@actor1_name, @actor1_movies, actor1_scores, years_won[:actor1]),
      actor2: actor_summary(@actor2_name, @actor2_movies, actor2_scores, years_won[:actor2]),
      shared_movies_count: shared_movies.size,
      total_years: sorted_years.size,
      years_with_winners: year_winners.size,
      ties: years_won[:ties],
      overall_winner: overall_winner
    }
  end

  def actor_summary(name, movies, scores, years_won)
    { name: name, average_score: scores[:average], total_movies: movies.size,
      rated_movies: scores[:count], years_won: years_won }
  end
end
