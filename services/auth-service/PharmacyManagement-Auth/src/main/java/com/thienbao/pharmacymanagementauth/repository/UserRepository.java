package com.thienbao.pharmacymanagementauth.repository;

import com.thienbao.pharmacymanagementauth.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UserRepository extends JpaRepository<User, Long> {

	Optional<User> findByUsername(String username);

	boolean existsByUsername(String username);

	Optional<User> findByProviderId(String providerId);

	boolean existsByProviderId(String providerId);

	Optional<User> findFirstByEmailIgnoreCase(String email);

	@Query("SELECT u.role FROM User u WHERE u.username = :username")
	Optional<User.Role> findRoleByUsername(@Param("username") String username);

	List<User> findAllByRole(User.Role role);

	List<User> findAllByStatus(User.Status status);

	List<User> findAllByRoleAndStatus(User.Role role, User.Status status);

}