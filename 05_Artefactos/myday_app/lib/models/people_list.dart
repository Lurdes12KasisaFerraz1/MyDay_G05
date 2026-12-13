/// Que pessoas mostra o ecrã de pessoas.
enum PeopleList {
  followers('Seguidores', 'Ainda ninguém te segue.'),
  following('A seguir', 'Ainda não segues ninguém.'),
  everyone('Pessoas no MyDay', 'Não há pessoas para mostrar.');

  const PeopleList(this.title, this.emptyText);

  final String title;
  final String emptyText;
}
