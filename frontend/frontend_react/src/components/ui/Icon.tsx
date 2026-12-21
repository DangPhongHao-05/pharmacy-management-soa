import type React from "react";
import {
  AdjustmentsHorizontalIcon,
  ArchiveBoxIcon,
  ArrowDownTrayIcon,
  ArrowLeftIcon,
  ArrowLeftStartOnRectangleIcon,
  ArrowPathIcon,
  ArrowRightEndOnRectangleIcon,
  ArrowRightIcon,
  ArrowTopRightOnSquareIcon,
  ArrowsRightLeftIcon,
  ArrowUpIcon,
  ArrowUpTrayIcon,
  BanknotesIcon,
  Bars2Icon,
  Bars3BottomLeftIcon,
  BeakerIcon,
  BellIcon,
  BoltIcon,
  BookmarkIcon,
  BuildingOffice2Icon,
  CalendarIcon,
  CameraIcon,
  ChartBarIcon,
  ChatBubbleLeftIcon,
  CheckBadgeIcon,
  CheckCircleIcon,
  CheckIcon,
  ChevronDownIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  ChevronUpIcon,
  ClockIcon,
  CloudIcon,
  Cog6ToothIcon,
  CommandLineIcon,
  ComputerDesktopIcon,
  DocumentDuplicateIcon,
  DocumentTextIcon,
  EllipsisVerticalIcon,
  EnvelopeIcon,
  ExclamationCircleIcon,
  ExclamationTriangleIcon,
  EyeIcon,
  EyeSlashIcon,
  FolderIcon,
  FunnelIcon,
  GlobeAltIcon,
  HomeIcon,
  IdentificationIcon,
  InboxArrowDownIcon,
  InboxIcon,
  InformationCircleIcon,
  KeyIcon,
  ListBulletIcon,
  LockClosedIcon,
  MagnifyingGlassIcon,
  MagnifyingGlassMinusIcon,
  MapPinIcon,
  MoonIcon,
  PaperAirplaneIcon,
  PencilSquareIcon,
  PlusIcon,
  PrinterIcon,
  QrCodeIcon,
  ShieldCheckIcon,
  ShoppingCartIcon,
  Square3Stack3DIcon,
  Squares2X2Icon,
  SunIcon,
  TagIcon,
  TrashIcon,
  UserGroupIcon,
  UserIcon,
  UserMinusIcon,
  UserPlusIcon,
  XCircleIcon,
  XMarkIcon,
} from "@heroicons/react/24/outline";

export interface IconProps extends React.SVGAttributes<SVGSVGElement> {
  name: string;
  size?: number | string;
  className?: string;
  style?: React.CSSProperties;
}

type HeroIconComponent = React.ComponentType<
  React.SVGAttributes<SVGSVGElement>
>;

const ICON_MAP: Record<string, HeroIconComponent> = {
  add: PlusIcon,
  add_business: BuildingOffice2Icon,
  admin_panel_settings: ShieldCheckIcon,
  apps: Squares2X2Icon,
  arrow_back: ArrowLeftIcon,
  arrow_forward: ArrowRightIcon,
  badge: IdentificationIcon,
  building: BuildingOffice2Icon,
  calendar_today: CalendarIcon,
  chat: ChatBubbleLeftIcon,
  check: CheckIcon,
  check_circle: CheckCircleIcon,
  chevron_right: ChevronRightIcon,
  close: XMarkIcon,
  content_copy: DocumentDuplicateIcon,
  dashboard: Squares2X2Icon,
  delete: TrashIcon,
  description: DocumentTextIcon,
  domain: BuildingOffice2Icon,
  edit: PencilSquareIcon,
  email: EnvelopeIcon,
  error: ExclamationCircleIcon,
  expand_less: ChevronUpIcon,
  expand_more: ChevronDownIcon,
  filter_list: FunnelIcon,
  group: UserGroupIcon,
  group_add: UserPlusIcon,
  group_off: UserMinusIcon,
  home: HomeIcon,
  how_to_reg: CheckBadgeIcon,
  inbox: InboxIcon,
  info: InformationCircleIcon,
  key: KeyIcon,
  lock: LockClosedIcon,
  lock_reset: ArrowPathIcon,
  login: ArrowRightEndOnRectangleIcon,
  logout: ArrowLeftStartOnRectangleIcon,
  mail: EnvelopeIcon,
  menu: Bars2Icon,
  more_vert: EllipsisVerticalIcon,
  move_up: ArrowUpIcon,
  notes: DocumentTextIcon,
  person: UserIcon,
  person_add: UserPlusIcon,
  pin: MapPinIcon,
  public: GlobeAltIcon,
  push_pin: BookmarkIcon,
  science: BeakerIcon,
  search: MagnifyingGlassIcon,
  search_off: MagnifyingGlassMinusIcon,
  send: PaperAirplaneIcon,
  settings: Cog6ToothIcon,
  shield_person: ShieldCheckIcon,
  sliders: AdjustmentsHorizontalIcon,
  sort: Bars3BottomLeftIcon,
  verified_user: ShieldCheckIcon,
  visibility: EyeIcon,
  visibility_off: EyeSlashIcon,
  warning: ExclamationTriangleIcon,
  devices: ComputerDesktopIcon,
  qr_code: QrCodeIcon,
  swap_horiz: ArrowsRightLeftIcon,
  notifications: BellIcon,
  history: ClockIcon,
  category: TagIcon,
  schedule: ClockIcon,
  assignment_return: InboxArrowDownIcon,
  hand_over: ArrowDownTrayIcon,
  download: ArrowDownTrayIcon,
  print: PrinterIcon,
  camera: CameraIcon,
  upload: ArrowUpTrayIcon,
  refresh: ArrowPathIcon,
  open_in_new: ArrowTopRightOnSquareIcon,
  sun: SunIcon,
  moon: MoonIcon,
  chevron_left: ChevronLeftIcon,
  view_list: ListBulletIcon,
  grid_view: Squares2X2Icon,
  bolt: BoltIcon,
  folder: FolderIcon,
  command: CommandLineIcon,
  add_shopping_cart: ShoppingCartIcon,
  analytics: ChartBarIcon,
  cancel: XCircleIcon,
  cloud_off: CloudIcon,
  inventory_2: ArchiveBoxIcon,
  layers: Square3Stack3DIcon,
  payments: BanknotesIcon,
  qr_code_2: QrCodeIcon,
  receipt_long: DocumentTextIcon,
  tune: AdjustmentsHorizontalIcon,
};

export function Icon({
  name,
  size,
  className = "",
  style,
  ...props
}: IconProps) {
  const numericSize =
    typeof size === "number"
      ? size
      : typeof size === "string" && /^\d+(\.\d+)?$/.test(size)
      ? Number(size)
      : 18;

  const dimension =
    size !== undefined
      ? typeof size === "number"
        ? `${size}px`
        : size
      : "1em";

  const strokeWidth = numericSize <= 16 ? 1.5 : 1.35;
  const Component = ICON_MAP[name] ?? InformationCircleIcon;

  return (
    <Component
      strokeWidth={strokeWidth}
      className={`inline-block shrink-0 select-none align-middle ${className}`}
      style={{
        width: dimension,
        height: dimension,
        ...style,
      }}
      aria-hidden="true"
      {...props}
    />
  );
}
