#!/bin/bash

PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"

# Generar número aleatorio entre 1 and 1000
SECRET_NUMBER=$(( RANDOM % 1000 + 1 ))

echo "Enter your username:"
read USERNAME

# Buscar al usuario en la base de datos
USER_DATA=$($PSQL "SELECT games_played, best_game FROM users WHERE username='$USERNAME';")

if [[ -z $USER_DATA ]]
then
  # Mensaje exacto para usuario nuevo
  echo "Welcome, $USERNAME! It looks like this is your first time here."
  # Insertar en la base de datos dejando el récord como NULL inicialmente
  INSERT_USER_RESULT=$($PSQL "INSERT INTO users(username, games_played, best_game) VALUES('$USERNAME', 0, NULL);")
else
  # Mensaje exacto para usuario existente
  echo "$USER_DATA" | while IFS="|" read GAMES_PLAYED BEST_GAME
  do
    echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
  done
fi

echo "Guess the secret number between 1 and 1000:"
GUESS_COUNT=0

while true
do
  read GUESS
  
  # Validar si es un número entero válido
  if [[ ! $GUESS =~ ^[0-9]+$ ]]
  then
    echo "That is not an integer, guess again:"
  else
    # Si es un entero válido, sumamos el intento
    ((GUESS_COUNT++))
    
    if [[ $GUESS -eq $SECRET_NUMBER ]]
    then
      echo "You guessed it in $GUESS_COUNT tries. The secret number was $SECRET_NUMBER. Nice job!"
      break
    elif [[ $GUESS -gt $SECRET_NUMBER ]]
    then
      echo "It's lower than that, guess again:"
    else
      echo "It's higher than that, guess again:"
    fi
  fi
done

# --- ACTUALIZAR ESTADÍSTICAS EN LA BASE DE DATOS ---
# Volver a consultar datos limpios
CURRENT_STATS=$($PSQL "SELECT games_played, best_game FROM users WHERE username='$USERNAME';")
echo "$CURRENT_STATS" | while IFS="|" read GAMES_PLAYED BEST_GAME
do
  NEW_GAMES=$(( GAMES_PLAYED + 1 ))
  
  # Si es la primera partida (best_game es NULL/vacío) o si mejoró su récord anterior
  if [[ -z $BEST_GAME || $GUESS_COUNT -lt $BEST_GAME ]]
  then
    UPDATE_RESULT=$($PSQL "UPDATE users SET games_played=$NEW_GAMES, best_game=$GUESS_COUNT WHERE username='$USERNAME';")
  else
    UPDATE_RESULT=$($PSQL "UPDATE users SET games_played=$NEW_GAMES WHERE username='$USERNAME';")
  fi
done
