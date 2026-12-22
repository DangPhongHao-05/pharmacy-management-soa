import { Router } from 'express';
import { asyncHandler } from '../utils/asyncHandler.js';
import { requireRole, requireUser } from '../middlewares/auth.js';
import * as customerController from '../controllers/customer.controller.js';

const router = Router();

router.get('/', requireUser, asyncHandler(customerController.listCustomers));
router.post('/', requireUser, asyncHandler(customerController.createCustomer));
router.get('/:customerId', requireUser, asyncHandler(customerController.getCustomer));
router.get('/:customerId/points', requireUser, asyncHandler(customerController.listCustomerPoints));
router.post('/:customerId/points/redeem', requireUser, asyncHandler(customerController.redeemPoints));
router.post('/:customerId/points/adjust', requireUser, requireRole('MANAGER'), asyncHandler(customerController.adjustPoints));
router.get('/:customerId/zalo-otp', requireUser, asyncHandler(customerController.getCustomerZaloOtp));
router.post('/:customerId/zalo-otp', requireUser, asyncHandler(customerController.issueCustomerZaloOtp));

export default router;
